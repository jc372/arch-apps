# The shared part of every jig. Sourced by bin/jigs; read it with the item you're looking at.
#
# A jig is a short bash file in catalog/items/ that sets a few variables and, if it needs to, defines steps:
#
#   NAME, SUMMARY, CATEGORY   what the app shows
#   FROM                      which project's installer this follows (Bazzite, CachyOS, Omarchy) or "jigs"
#   PACKAGES=(...)            packages from this system's repos: Arch Linux ARM / Arch Linux, [omarchy], [cachyos]
#   DEPENDS=(...)             supporting packages it installs but never removes (other things may use them)
#   FLATPAK=app.id            used from Flathub when the repos don't have PACKAGES for this machine
#   ORIGIN                    where a script item's software comes from, when it isn't PACKAGES or FLATPAK
#   NEEDS=(item ...)          other items installed first
#   KIND=action               a one-off task (a fix) rather than something installed
#   KIND=script SCRIPT=f.sh   an x86 app: x86/f.sh installs it, run by you; the app links to it and never runs it
#
#   root_install, user_install, root_remove, user_remove   extra steps after installing or before removing:
#                                                          root_* run as root, user_* as you
#   root_run, user_run        the steps of an action
#   is_installed              when pacman or flatpak can't tell (exit 0 = installed)
#   for_this_machine          for an item made for particular hardware: exit 0 on the computers it's for. Elsewhere
#                             it isn't listed, and installing it is refused. device_tree_is helps.
#
# Steps must not depend on what the install itself changes (whether a package is installed yet, say): the review
# runs them with PLAN=1 beforehand, and has to show the same commands that will run.
#
#   PACKAGES_apt, PACKAGES_dnf, PACKAGES_zypper (and DEPENDS_…)   the same on Debian/Ubuntu, Fedora and openSUSE.
#                             Package names are never guessed: without these, another distro gets the Flathub app, or
#                             the item isn't listed there.
#   PREFER=repos              use the repo package even when a verified Flathub app exists (say why in a comment)
#   ANYDISTRO=1               the item's own steps work on every distro (check $PM in them)
#
# Every step goes through run(), which prints the command before running it. With PLAN=1 it only prints, which is
# how the app shows exactly what will happen before you agree to it.

PLAN=${PLAN:-0}

# ── Which system this is ──────────────────────────────────────────────────────────────────────────────────────────

os_field() { ( . "${TEST_OS_RELEASE:-/etc/os-release}" 2>/dev/null; printf '%s' "${!1:-}" ); }

# pacman, apt, dnf, zypper, or none (image-based systems such as Bazzite or Silverblue: Flathub only). Decided by the
# distro's own name, not by what's on PATH (Debian has a game called pacman).
pkg_manager() {
  [[ -e ${TEST_OSTREE:-/run/ostree-booted} ]] && { echo none; return; }
  case " $(os_field ID) $(os_field ID_LIKE) " in
    *" arch "*|*" archarm "*) echo pacman ;;
    *" debian "*|*" ubuntu "*) echo apt ;;
    *" fedora "*|*" rhel "*) echo dnf ;;
    *suse*) echo zypper ;;
    *) echo none ;;
  esac
}
[[ -n ${PM:-} ]] || PM=$(pkg_manager)

# After an item is read: on a distro other than Arch, its own package names, or nothing.
for_distro() {
  UNSUPPORTED=''
  [[ $PM == pacman ]] && return 0
  local packages="PACKAGES_$PM[@]" depends="DEPENDS_$PM[@]" have=''
  PACKAGES=() DEPENDS=()
  if declare -p "PACKAGES_$PM" >/dev/null 2>&1; then PACKAGES=("${!packages}"); have=1; fi
  if declare -p "DEPENDS_$PM" >/dev/null 2>&1; then DEPENDS=("${!depends}"); have=1; fi
  # Image-based systems take no packages from here: Flathub or nothing.
  if [[ $PM == none ]]; then PACKAGES=() DEPENDS=() have=''; fi
  [[ -n $have || -n ${FLATPAK:-} || -n ${ANYDISTRO:-} || ${KIND:-} == script ]] || UNSUPPORTED=1
}

# pkg_available NAME...: whether the system's repos have every one of them.
pkg_available() {
  local p
  case $PM in
    pacman) pacman -Sp --print-format '%r' "$@" >/dev/null 2>&1 ;;
    apt) for p in "$@"; do LC_ALL=C apt-cache policy "$p" 2>/dev/null | grep -q '^ *Candidate: [^(]' || return 1; done ;;
    dnf) for p in "$@"; do [[ -n $(dnf -q repoquery --qf '%{name}\n' "$p" 2>/dev/null) ]] || return 1; done ;;
    zypper) for p in "$@"; do LC_ALL=C zypper -n info "$p" 2>/dev/null | grep -q '^Repository' || return 1; done ;;
    *) return 1 ;;
  esac
}

pkg_installed() {
  local p
  case $PM in
    pacman) pacman -Q "$@" >/dev/null 2>&1 ;;
    apt) for p in "$@"; do [[ $(dpkg-query -W -f='${db:Status-Status}' "$p" 2>/dev/null) == installed ]] || return 1; done ;;
    dnf|zypper) rpm -q "$@" >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}

# Install from the system's repos. Signature checking is never turned off; dnf's is turned on for every repo.
pkg_install() {
  case $PM in
    # -Syu with the install: Arch doesn't support installing new packages onto an out-of-date system.
    pacman) run pacman -Syu --needed --noconfirm "$@" ;;
    apt) run apt-get update; run env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" ;;
    dnf) run dnf install -y '--setopt=*.gpgcheck=1' "$@" ;;
    zypper) run zypper --non-interactive install "$@" ;;
    *) say "This system takes no packages from here."; return 1 ;;
  esac
}

pkg_remove() {
  case $PM in
    pacman) run pacman -Rns --noconfirm "$@" ;;
    apt) run env DEBIAN_FRONTEND=noninteractive apt-get remove -y "$@" ;;
    dnf) run dnf remove -y "$@" ;;
    zypper) run zypper --non-interactive remove "$@" ;;
    *) return 1 ;;
  esac
}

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
  if [[ -n ${UNSUPPORTED:-} ]]; then echo "none: this jig hasn't been written for $(distro_name) yet"; return; fi
  if [[ ${KIND:-} == script ]]; then echo "x86 script"; return; fi
  local packaged=''
  # What's already installed from the repos stays described that way, so it's recognised and removed correctly.
  if (( ${#PACKAGES[@]} )) && pkg_installed "${PACKAGES[@]}"; then echo repos; return; fi
  if (( ${#PACKAGES[@]} )) && pkg_available "${PACKAGES[@]}"; then
    packaged=1
    # The distro's own repos first. When only another repo has it, a Flathub app from a verified publisher is
    # preferred over that repo.
    if [[ -z ${FLATPAK:-} || ${PREFER:-} == repos ]] || only_distro_repos || ! flathub_has "$FLATPAK" || ! flathub_verified "$FLATPAK"; then
      echo repos; return
    fi
  fi
  if [[ -n ${FLATPAK:-} ]] && flathub_has "$FLATPAK"; then echo flatpak; return; fi
  [[ -n $packaged ]] && { echo repos; return; }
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
  # The package each name resolves to comes last in its own list (after what it needs), even when another package
  # provides the name (mise: mise-bin).
  local name
  for name in "${all[@]}"; do
    repo_of "$name" | tail -1
  done | paste -sd' '
}

# repo_of NAME: "repo/name" lines; with pacman and apt, one for everything that would be installed with it.
repo_of() {
  local repo
  case $PM in
    pacman) pacman -Sp --print-format '%r/%n' "$1" 2>/dev/null ;;
    apt)   # the origin of each package apt would fetch: "Inst name [old] (version Origin:release/suite [arch])"
      LC_ALL=C apt-get -s -q install --reinstall "$1" 2>/dev/null \
        | sed -nE 's/^Inst ([^ ]+) (\[[^]]*\] )?\([^ ]+ ([^:,]+):.*/\3|\1/p' | tr ' ' '_' | tr '|' '/' ;;
    dnf) repo=$(dnf -q repoquery --latest-limit=1 --qf '%{repoid}\n' "$1" 2>/dev/null | head -1)
         [[ -z $repo ]] || echo "$repo/$1" ;;
    zypper) repo=$(LC_ALL=C zypper -n info "$1" 2>/dev/null | sed -n 's/^Repository *: *//p' | head -1)
         [[ -z $repo ]] || echo "${repo// /_}/$1" ;;
  esac
}

# Whether REPO is one of the distro's own.
distro_repo() {
  case $PM in
    pacman) [[ $1 =~ ^(core|extra|multilib|alarm)$ ]] ;;
    apt) case $(os_field ID) in
           debian|raspbian) [[ $1 == Debian || $1 == Debian-Security || $1 == Debian_Backports ]] ;;
           ubuntu) [[ $1 == Ubuntu ]] ;;
           *) [[ $1 == Debian || $1 == Debian-Security || $1 == Ubuntu || ${1,,} == "$(os_field ID)" ]] ;;
         esac ;;
    dnf) [[ $1 =~ ^(fedora|updates|fedora-cisco-openh264|baseos|appstream|crb|extras)$ ]] ;;
    zypper) LC_ALL=C zypper -n lr -u 2>/dev/null | grep -F "${1//_/ }" \
              | grep -qE 'https?://(download|cdn)\.opensuse\.org/(tumbleweed|distribution|update|ports|source)/' ;;
    *) return 1 ;;
  esac
}

only_distro_repos() {
  local name line
  for name in "${PACKAGES[@]}" "${DEPENDS[@]}"; do
    while IFS= read -r line; do
      [[ -z $line ]] || distro_repo "${line%%/*}" || return 1
    done < <(repo_of "$name")
  done
}

# Whether what comes from REPO has to be signed.
signed_repo() {
  local level
  case $PM in
    pacman)
      level=$(pacman-conf --repo="$1" SigLevel 2>/dev/null); [[ -n $level ]] || level=$(pacman-conf SigLevel 2>/dev/null)
      grep -q '^PackageRequired$' <<<"$level" && ! grep -q '^PackageTrustAll$' <<<"$level" ;;
    # apt and zypper refuse unsigned repos unless a source says otherwise; dnf is told to check every one (pkg_install).
    apt) ! grep -rqsiE '^[^#]*(trusted *[=:] *yes|allow-insecure *[=:] *yes)' "${TEST_APT_DIR:-/etc/apt}"/sources.list* ;;
    zypper) ! grep -rqsE '^ *(gpgcheck|repo_gpgcheck|pkg_gpgcheck) *= *(0|off|false) *$' /etc/zypp/repos.d ;;
    dnf) return 0 ;;
    *) return 1 ;;
  esac
}

# Flathub publishes which apps come from their own developers ("verified"). Kept for a day; no answer means no.
flathub_verified() {
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/jigs/verified-$1
  if [[ ! -s $cache || -n $(find "$cache" -mmin +1440 2>/dev/null) ]]; then
    mkdir -p "$(dirname "$cache")" || return 1
    curl -fsS --proto '=https' --max-time 10 "https://flathub.org/api/v2/verification/$1/status" 2>/dev/null \
      | python3 -I -c 'import json,sys; print("yes" if json.load(sys.stdin).get("verified") is True else "no")' >"$cache.new" 2>/dev/null \
      && mv "$cache.new" "$cache" || { rm -f "$cache.new"; return 1; }
  fi
  [[ $(<"$cache") == yes ]]
}

# A "flathub" remote that isn't Flathub's, or doesn't check signatures, is refused.
flathub_remote_safe() {
  local line
  line=$(flatpak remotes --system --columns=name,url,options 2>/dev/null | awk -F'\t' '$1 == "flathub"')
  [[ -z $line ]] && return 0   # not set up yet: added from Flathub's own file, which carries its key
  [[ $(cut -f2 <<<"$line") == https://dl.flathub.org/repo/ && $line != *no-gpg-verify* ]]
}

# ── How much to trust where an item comes from ────────────────────────────────────────────────────────────────────
# Prints "LEVEL<tab>why". distro and verified install as they are; third-party and direct need you to say yes
# (jigs --allow-third-party); unsigned is refused.
#   distro       the distro's own signed repos, or only commands and files that come with Jigs
#   verified     a Flathub app from its own developer
#   third-party  signed, from someone else: another package repo, a community Flathub build, a project's release
#   direct       downloaded from a vendor's site, outside any signed repo
trust_rank() { case $1 in distro) echo 0 ;; verified) echo 1 ;; third-party) echo 2 ;; direct) echo 3 ;; *) echo 4 ;; esac; }
trust_of() {
  local source=${1:-$(source_of)} level=distro why=() name line repo hooks
  note() { (( $(trust_rank "$1") > $(trust_rank "$level") )) && level=$1; why+=("$2"); }
  case $source in
    none:*) printf 'distro\t\n'; return ;;
    "x86 script") printf "direct\tdownloads the app from its maker, outside any package repo\n"; return ;;
    flatpak)
      if ! flathub_remote_safe; then note unsigned "the flathub remote here isn't Flathub's signed one"
      elif flathub_verified "$FLATPAK"; then note verified "Flathub, published by the app's own developer"
      else note third-party "Flathub, packaged by someone other than the app's developer"; fi ;;
  esac
  local seen=" " check=("${DEPENDS[@]}")
  [[ $source == repos ]] && check+=("${PACKAGES[@]}")
  for name in "${check[@]}"; do
    while IFS= read -r line; do
      repo=${line%%/*}
      [[ -z $repo || $seen == *" $repo "* ]] && continue
      seen+="$repo "
      if ! signed_repo "$repo"; then note unsigned "the $repo repo doesn't require signatures"
      elif ! distro_repo "$repo"; then note third-party "the $repo repo, which isn't $(distro_name)'s own"; fi
    done < <(repo_of "$name")
  done
  hooks=$(declare -f root_install user_install root_run user_run 2>/dev/null)
  [[ $hooks == *release_package* ]] && note third-party "a GitHub release outside the distro's repos, signed by thinhammer"
  [[ $hooks == *"git clone"* ]] && note third-party "builds a pinned commit from GitHub"
  printf '%s\t%s\n' "$level" "$(IFS=';'; echo "${why[*]}")"
}

# Where the item's files come from, in words, as this system's pacman would fetch them: Arch Linux ARM (or Arch
# Linux) first, and Omarchy's repo named as such, with what it supplies, since it's a separate, smaller project.
where_of() {
  local source=${1:-$(source_of)} repos=${2:-$(repos_of || true)} omarchy public
  case $source in
    repos|script)
      omarchy=$(tr ' ' '\n' <<<"$repos" | sed -n 's|^omarchy/||p' | paste -sd' ')
      public=$(tr ' ' '\n' <<<"$repos" | sed -n '/^omarchy\//d; s|/.*||p' | sort -u | paste -sd' ')
      if [[ -n $omarchy ]]; then
        # Omarchy's build of a package another repo also has: only because this system lists [omarchy] first.
        local only=() also=() p
        for p in $omarchy; do
          if pacman -Si "$p" 2>/dev/null | grep -E '^Repository' | grep -qv omarchy; then also+=("$p"); else only+=("$p"); fi
        done
        printf 'From Omarchy'"'"'s package repo (pkgs.omarchy.org, signed by Omarchy): %s.' "$omarchy"
        (( ${#only[@]} )) && printf ' %s does not package %s for %s.' "$(distro_name)" "${only[*]}" "$(uname -m)"
        (( ${#also[@]} )) && printf ' %s also has %s; Omarchy'"'"'s build is used because this system lists [omarchy] first in /etc/pacman.conf.' "$(distro_name)" "${also[*]}"
        [[ -n $public ]] && printf ' The rest from %s.' "$(distro_name)"
        echo
      elif [[ -n $public ]]; then
        local own=1 r
        for r in $public; do distro_repo "$r" || own=''; done
        if [[ -n $own ]]; then echo "From $(distro_name)'s own repos ($public)."
        else echo "From these repos: $public. Not all of them are $(distro_name)'s own."; fi
      fi
      if [[ $source == script ]]; then
        if [[ -n ${ORIGIN:-} ]]; then echo "Downloaded from $ORIGIN."
        elif [[ ${KIND:-} == action ]]; then echo "Commands only: nothing is downloaded."
        else echo "Nothing is downloaded for this part: it writes settings and files that come with Jigs."; fi
      fi ;;
    "x86 script") echo "An x86 app, run through FEX-Emu. A script installs it in your home folder (no root) from the vendor's download: open it to read it, then run it in a terminal. $ORIGIN" ;;
    flatpak) echo "From Flathub (flathub.org), as a sandboxed Flatpak: $(distro_name) doesn't package it for $(uname -m)." ;;
    *) echo "${source#none: }" ;;
  esac
}
# Whether this computer's device tree names it COMPATIBLE (Arm laptops: "asus,zenbook-a16-ux3607oa"). Read-only.
device_tree_is() {
  local file=/sys/firmware/devicetree/base/compatible
  [[ -r $file ]] && tr '\0' '\n' <"$file" | grep -qxF "$1"
}

# Whether the item is for this computer: true unless it has a for_this_machine that says no.
for_here() { ! declare -F for_this_machine >/dev/null || for_this_machine; }

distro_name() {
  [[ $PM == pacman && $(os_field ID) == arch* ]] && { [[ $(uname -m) == aarch64 ]] && echo "Arch Linux ARM" || echo "Arch Linux"; return; }
  local name; name=$(os_field NAME); echo "${name:-this system}"
}

# Flathub's own list of the machines an app is built for, kept for a day. No account or personal data is sent.
flathub_has() {
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/jigs/flathub-$1
  if [[ ! -s $cache || -n $(find "$cache" -mmin +1440 2>/dev/null) ]]; then
    mkdir -p "$(dirname "$cache")"
    curl -fsS --max-time 10 "https://flathub.org/api/v2/summary/$1" 2>/dev/null \
      | python3 -I -c 'import json,sys; print(" ".join(json.load(sys.stdin).get("arches") or []))' >"$cache.new" 2>/dev/null \
      && mv "$cache.new" "$cache" || { rm -f "$cache.new"; return 1; }
  fi
  grep -qw "$(uname -m)" "$cache"
}

installed() {
  [[ -z ${UNSUPPORTED:-} ]] || return 1
  if declare -F is_installed >/dev/null; then is_installed; return; fi
  if [[ ${KIND:-} == script ]]; then local d=${XDG_DATA_HOME:-$HOME/.local/share}; [[ -x $d/jigs/x86/bin/${SCRIPT%.sh} || -x $d/arch-apps/x86/bin/${SCRIPT%.sh} ]]; return; fi
  if (( ${#PACKAGES[@]} )) && pkg_installed "${PACKAGES[@]}"; then return 0; fi
  [[ -n ${FLATPAK:-} ]] && flatpak info --system "$FLATPAK" >/dev/null 2>&1
}

# An app installed some other way (an AppImage, a build unpacked into ~/.local/opt): a launcher entry of its own in
# your applications folder or /usr/local's, with the item's name. Prints the entry. Such a copy is yours: jigs
# never installs a second one next to it, and never removes it.
by_hand() {
  [[ ${KIND:-} == action || ${KIND:-} == script ]] && return 1
  local folder file
  for folder in "${XDG_DATA_HOME:-$HOME/.local/share}/applications" /usr/local/share/applications; do
    for file in "$folder"/*.desktop; do
      [[ -f $file ]] && grep -qxF "Name=$NAME" "$file" && { printf '%s\n' "$file"; return 0; }
    done
  done
  return 1
}

# ── The root part of installing and removing. Runs as root. ──────────────────────────────────────────────────────

root_phase() {   # root_phase install|remove|run
  local action=$1 from
  from=$(source_of)
  case $action in
    install)
      case $from in
        repos)
          if [[ $PM == pacman ]]; then say "Install from the system's repos, updating the rest of the system with it (pacman needs both together):"
          else say "Install from the system's repos:"; fi
          pkg_install "${PACKAGES[@]}" "${DEPENDS[@]}" ;;
        flatpak)
          flatpak_ready
          if (( ${#DEPENDS[@]} )); then pkg_install "${DEPENDS[@]}"; fi
          say "Install from Flathub, for every user of this computer:"
          run flatpak install --system --noninteractive flathub "$FLATPAK" ;;
        none:*) say "Can't install: ${from#none: }"; return 1 ;;
        script) if (( ${#DEPENDS[@]} )); then pkg_install "${DEPENDS[@]}"; fi ;;
      esac
      if declare -F root_install >/dev/null; then root_install; fi ;;
    remove)
      if declare -F root_remove >/dev/null; then root_remove; fi
      if (( ${#PACKAGES[@]} )) && pkg_installed "${PACKAGES[@]}"; then
        pkg_remove "${PACKAGES[@]}"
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
  if ! command -v flatpak >/dev/null 2>&1; then
    say "Flatpak isn't installed yet: install it first."
    pkg_install flatpak
  fi
  if ! flatpak remotes --system 2>/dev/null | grep -q '^flathub'; then
    run flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  fi
}

# A package from a thinhammer GitHub release. The release's SHA256SUMS must be signed with the release key
# (SHA256SUMS.sig; tools/sign-release.sh), and the package must match it. Arch packages only.
# release_package REPO FILE-PATTERN   (the pattern may use {arch}: aarch64 or x86_64)
release_package() {
  local repo=$1 pattern=${2//\{arch\}/$(uname -m)} base dir file
  [[ $PM == pacman ]] || { say "$repo's release is installed here on Arch only."; return 1; }
  base=https://github.com/$repo/releases/latest/download
  if [[ $PLAN == 1 ]]; then dir=/tmp/jigs-release.XXXXXX; else dir=$(mktemp -d /tmp/jigs-release.XXXXXX); fi
  say "Download the latest release of $repo, check the signature on its SHA256SUMS, then the package against it:"
  run curl -fL --proto '=https' --max-time 300 -o "$dir/SHA256SUMS" "$base/SHA256SUMS" || {
    say "Couldn't reach $repo's releases."; return 1; }
  run curl -fL --proto '=https' --max-time 300 -o "$dir/SHA256SUMS.sig" "$base/SHA256SUMS.sig" || {
    say "This release of $repo isn't signed, so it isn't installed."; return 1; }
  verify_release "$dir" || { say "The signature on $repo's SHA256SUMS isn't the release key's: nothing installed."; return 1; }
  if [[ $PLAN == 1 ]]; then file=$pattern; else
    file=$(awk '{print $2}' "$dir/SHA256SUMS" | sed 's/^\*//' | grep -E "^$pattern\$" | sort -V | tail -1)
    [[ -n $file ]] || { say "The release has no file matching $pattern."; return 1; }
  fi
  run curl -fL --proto '=https' --max-time 600 -o "$dir/$file" "$base/$file" || return 1
  run sh -c "cd '$dir' && sha256sum --check --ignore-missing SHA256SUMS" || { say "The package doesn't match: nothing installed."; return 1; }
  run pacman -U --needed --noconfirm "$dir/$file"
  [[ $PLAN == 1 ]] || rm -rf "$dir"
}

# verify_release DIR: DIR/SHA256SUMS against DIR/SHA256SUMS.sig and the keys that came with the app (never the
# downloaded catalog's).
verify_release() {
  say "\$ ssh-keygen -Y verify -f $RELEASE_SIGNERS -I jigs-release -n jigs-release -s SHA256SUMS.sig < SHA256SUMS"
  [[ $PLAN == 1 ]] || ssh-keygen -Y verify -f "$RELEASE_SIGNERS" -I jigs-release -n jigs-release \
    -s "$1/SHA256SUMS.sig" <"$1/SHA256SUMS"
}
