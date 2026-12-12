# The shared part of every catalog item. Sourced by bin/arch-apps; read it with the item you're looking at.
#
# An item is a short bash file in catalog/items/ that sets a few variables and, if it needs to, defines steps:
#
#   NAME, SUMMARY, CATEGORY   what the app shows
#   FROM                      which project's installer this follows (Bazzite, CachyOS, Omarchy) or "arch-apps"
#   PACKAGES=(...)            packages from this system's repos: Arch Linux ARM / Arch Linux, [omarchy], [cachyos]
#   DEPENDS=(...)             supporting packages it installs but never removes (other things may use them)
#   FLATPAK=app.id            used from Flathub when the repos don't have PACKAGES for this machine
#   ORIGIN                    where a script item's software comes from, when it isn't PACKAGES or FLATPAK
#   NEEDS=(item ...)          other items installed first
#   KIND=action               a one-off task (a fix) rather than something installed
#
#   root_install, user_install, root_remove, user_remove   extra steps after installing or before removing:
#                                                          root_* run as root, user_* as you
#   root_run, user_run        the steps of an action
#   is_installed              when pacman or flatpak can't tell (exit 0 = installed)
#
# Steps must not depend on what the install itself changes (whether a package is installed yet, say): the review
# runs them with PLAN=1 beforehand, and has to show the same commands that will run.
#
# Every step goes through run(), which prints the command before running it. With PLAN=1 it only prints, which is
# how the app shows exactly what will happen before you agree to it.

PLAN=${PLAN:-0}

run() {
  printf '$ %s\n' "$(printf '%q ' "$@" | sed 's/ $//')"
  [[ $PLAN == 1 ]] || "$@"
}

say() { printf '%s\n' "$*"; }

# write FILE: the text comes from stdin, is shown, then written (only shown with PLAN=1).
write() {
  local text; text=$(cat)
  say "write $1:"; sed 's/^/  | /' <<<"$text"
  [[ $PLAN == 1 ]] || { mkdir -p "$(dirname "$1")"; printf '%s\n' "$text" >"$1"; }
}

# Where an item's software comes from on this machine: "pacman", "flatpak", or "none: <reason>".
source_of() {
  if (( ${#PACKAGES[@]} )); then
    if pacman -Sp --print-format '%r' "${PACKAGES[@]}" >/dev/null 2>&1; then echo pacman; return; fi
  fi
  if [[ -n ${FLATPAK:-} ]]; then
    if flathub_has "$FLATPAK"; then echo flatpak; return; fi
  fi
  if (( ${#PACKAGES[@]} )) || [[ -n ${FLATPAK:-} ]]; then
    echo "none: not available for $(uname -m) in this system's repos${FLATPAK:+ or on Flathub}"
  elif [[ ${KIND:-} == action ]] || declare -F root_install >/dev/null || declare -F user_install >/dev/null; then
    echo script
  else
    echo "none: nothing to install"
  fi
}

# Which repo each package comes from, for the app to show ("extra/moonlight-qt omarchy/sunshine").
repos_of() {
  local all=("${PACKAGES[@]}" "${DEPENDS[@]}")
  (( ${#all[@]} )) || return 0
  pacman -Sp --print-format '%r/%n' "${all[@]}" 2>/dev/null \
    | grep -E "/($(IFS='|'; echo "${all[*]}"))\$" | paste -sd' '
}

# Flathub's own list of the machines an app is built for, kept for a day. No account or personal data is sent.
flathub_has() {
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/arch-apps/flathub-$1
  if [[ ! -s $cache || -n $(find "$cache" -mmin +1440 2>/dev/null) ]]; then
    mkdir -p "$(dirname "$cache")"
    curl -fsS --max-time 10 "https://flathub.org/api/v2/summary/$1" 2>/dev/null \
      | python3 -I -c 'import json,sys; print(" ".join(json.load(sys.stdin).get("arches") or []))' >"$cache.new" 2>/dev/null \
      && mv "$cache.new" "$cache" || { rm -f "$cache.new"; return 1; }
  fi
  grep -qw "$(uname -m)" "$cache"
}

installed() {
  if declare -F is_installed >/dev/null; then is_installed; return; fi
  if (( ${#PACKAGES[@]} )) && pacman -Q "${PACKAGES[@]}" >/dev/null 2>&1; then return 0; fi
  [[ -n ${FLATPAK:-} ]] && flatpak info --system "$FLATPAK" >/dev/null 2>&1
}

# ── The root part of installing and removing. Runs as root. ──────────────────────────────────────────────────────

root_phase() {   # root_phase install|remove|run
  local action=$1 from
  from=$(source_of)
  case $action in
    install)
      case $from in
        pacman)
          # -Syu with the install: Arch doesn't support installing new packages onto an out-of-date system.
          say "Install from the system's repos, updating the rest of the system with it (Arch needs both together):"
          run pacman -Syu --needed --noconfirm "${PACKAGES[@]}" "${DEPENDS[@]}" ;;
        flatpak)
          flatpak_ready
          if (( ${#DEPENDS[@]} )); then run pacman -Syu --needed --noconfirm "${DEPENDS[@]}"; fi
          say "Install from Flathub, for every user of this computer:"
          run flatpak install --system --noninteractive flathub "$FLATPAK" ;;
        none:*) say "Can't install: ${from#none: }"; return 1 ;;
        script) if (( ${#DEPENDS[@]} )); then run pacman -Syu --needed --noconfirm "${DEPENDS[@]}"; fi ;;
      esac
      if declare -F root_install >/dev/null; then root_install; fi ;;
    remove)
      if declare -F root_remove >/dev/null; then root_remove; fi
      if (( ${#PACKAGES[@]} )) && pacman -Q "${PACKAGES[@]}" >/dev/null 2>&1; then
        run pacman -Rns --noconfirm "${PACKAGES[@]}"
      elif [[ -n ${FLATPAK:-} ]] && flatpak info --system "$FLATPAK" >/dev/null 2>&1; then
        run flatpak uninstall --system --noninteractive "$FLATPAK"
      fi ;;
    run)
      if declare -F root_run >/dev/null; then root_run; fi ;;
  esac
}

user_phase() {   # user_phase install|remove|run
  case $1 in
    install) if declare -F user_install >/dev/null; then user_install; fi ;;
    remove)  if declare -F user_remove >/dev/null; then user_remove; fi ;;
    run)     if declare -F user_run >/dev/null; then user_run; fi ;;
  esac
}

# Flatpak and the Flathub remote, the first time an app comes from there (as Omarchy's and CachyOS's installers do).
flatpak_ready() {
  if ! pacman -Q flatpak >/dev/null 2>&1; then
    say "Flatpak isn't installed yet: install it first."
    run pacman -Syu --needed --noconfirm flatpak
  fi
  if ! flatpak remotes --system 2>/dev/null | grep -q '^flathub'; then
    run flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  fi
}

# A package from one of jc372's GitHub releases, checked against the release's SHA256SUMS.
# release_package REPO FILE-PATTERN   (the pattern may use {arch}: aarch64 or x86_64)
release_package() {
  local repo=$1 pattern=${2//\{arch\}/$(uname -m)} base dir file
  base=https://github.com/$repo/releases/latest/download
  dir=$(mktemp -d)
  say "Download the latest release of $repo, and check it against the release's SHA256SUMS:"
  run curl -fL --max-time 300 -o "$dir/SHA256SUMS" "$base/SHA256SUMS" || {
    say "Couldn't reach $repo's releases (the project may not be public yet)."; return 1; }
  if [[ $PLAN == 1 ]]; then file=$pattern; else
    file=$(awk '{print $2}' "$dir/SHA256SUMS" | sed 's/^\*//' | grep -E "^$pattern\$" | sort -V | tail -1)
    [[ -n $file ]] || { say "The release has no file matching $pattern."; return 1; }
  fi
  run curl -fL --max-time 600 -o "$dir/$file" "$base/$file"
  run sh -c "cd '$dir' && sha256sum --check --ignore-missing SHA256SUMS"
  run pacman -U --needed --noconfirm "$dir/$file"
  [[ $PLAN == 1 ]] || rm -rf "$dir"
}
