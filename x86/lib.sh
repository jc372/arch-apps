# x86/lib.sh: shared by the x86 app scripts here. Each script installs one x86-only app for you (no root) and starts
# it through FEX-Emu, which runs x86 Linux programs on ARM. Read a script before running it:
#
#   bash x86/discord.sh plan      what it would run, without running it
#   bash x86/discord.sh           install, or update to the vendor's latest
#   bash x86/discord.sh remove    take it away again
#
# Where things go (nothing outside your home folder):
#   ~/.local/share/jigs/x86/<app>/                      the vendor's files, as downloaded and unpacked
#   ~/.local/share/jigs/x86/<app>/jigs-x86.txt     where they came from, when, and their SHA-256
#   ~/.local/share/jigs/x86/bin/<app>                   the launcher: starts the app through FEX
#   ~/.local/share/applications/jigs-x86-<app>.desktop  its entry in the app menu
#   ~/.local/share/jigs/x86/rootfs/Ubuntu_24_04.ero     x86 system files for apps with a window (below)
#
# Apps with a window need x86 graphics libraries (Mesa). Omarchy's FEX image leaves them out (its
# mesa-aurora-fex-guest layer supplies them, but that replaces this system's Mesa with Omarchy's build), so the
# first such app fetches FEX's own Ubuntu 24.04 image with FEXRootFSFetcher (about 850 MB) into the folder above,
# and its launcher points FEX at it with FEX_ROOTFS. Nothing else changes: Steam and other FEX programs keep
# Omarchy's image, and your FEX settings are put back as they were. It goes when the last x86 app is removed.
#
# FEX-Emu comes from Omarchy's package repo (fex-emu, with its x86 system files in fex-emu-rootfs-arch): install it
# with Jigs (System → FEX-Emu) or `sudo pacman -S fex-emu`. These scripts never ask for root.
#
# Whether an app works through FEX is a judgment from how it's built, not a promise: Electron, Qt and .NET apps
# usually do. If one doesn't start, its launcher prints FEX's error; `bash x86/<app>.sh remove` cleans up.
set -euo pipefail

X86_HOME=${XDG_DATA_HOME:-$HOME/.local/share}/jigs/x86
# Apps installed before the rename stay where their launchers point.
OLD_X86_HOME=${XDG_DATA_HOME:-$HOME/.local/share}/arch-apps/x86
if [[ -d $OLD_X86_HOME && ! -d $X86_HOME ]]; then X86_HOME=$OLD_X86_HOME; fi
APPS_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/applications
ACTION=${1:-install}
PLAN=0; [[ $ACTION == plan ]] && PLAN=1
DIR=$X86_HOME/$ID
WORK=""
GRAPHICAL=${GRAPHICAL:-1}                       # 0 for command-line apps: Omarchy's FEX image is enough for them
ROOTFS=$X86_HOME/rootfs/Ubuntu_24_04.ero

say() { printf '%s\n' "$*"; }
die() { printf '%s: %s\n' "$ID" "$*" >&2; exit 1; }
# Every command that changes something is shown first; with "plan" it's only shown.
run() { printf '  $ %s\n' "$*"; (( PLAN )) || "$@"; }

need_fex() {
  command -v FEX >/dev/null && return 0
  (( PLAN )) && { say "  (FEX-Emu isn't installed yet: the install would stop here until it is.)"; return 0; }
  die "FEX-Emu isn't installed. Install it with Jigs (System → FEX-Emu), or: sudo pacman -S fex-emu"
}

# FEX needs 4 KiB memory pages. Snapdragon kernels use them; on a 16 KiB kernel (Apple chips), userpages gives the
# app a 4 KiB process tree.
fex_prefix() {
  [[ $(getconf PAGESIZE) == 4096 ]] && return 0
  command -v userpages >/dev/null || die "this kernel uses $(getconf PAGESIZE)-byte pages and userpages isn't installed"
  printf 'userpages 4k '
}

# The x86 system image for apps with a window, fetched once and shared by them (see the top of this file).
need_rootfs() {
  (( GRAPHICAL )) || return 0
  [[ -f $ROOTFS ]] && { say "  x86 system image: $ROOTFS (already here)"; return 0; }
  local fexconf=${XDG_CONFIG_HOME:-$HOME/.config}/fex-emu/Config.json fexdir=${XDG_DATA_HOME:-$HOME/.local/share}/fex-emu/RootFS
  say "  x86 system image with graphics libraries, from FEX's servers (FEXRootFSFetcher; about 850 MB):"
  [[ -f $fexconf ]] && run cp "$fexconf" "$WORK/fex-Config.json"
  run FEXRootFSFetcher --assume-yes --as-is --distro-name=ubuntu --distro-version=24.04 --force-ui=tty
  run mkdir -p "$(dirname "$ROOTFS")"
  run mv "$fexdir/Ubuntu_24_04.ero" "$ROOTFS"
  # FEXRootFSFetcher makes the image this user's default for all of FEX; put that back.
  if (( PLAN )); then
    say "  (then puts your own FEX settings, $fexconf, back as they were)"
  elif [[ -f $WORK/fex-Config.json ]]; then
    run cp "$WORK/fex-Config.json" "$fexconf"
  else
    run rm -f "$fexconf"
  fi
  (( PLAN )) || say "  SHA-256 of the image: $(sha256sum "$ROOTFS" | cut -d' ' -f1)"
}

# fetch URL [SHA256] [FILE NAME]: download into the work folder over HTTPS. With a checksum the vendor published, a mismatch
# stops everything; without one, the file's SHA-256 is printed and recorded so you can compare it later.
fetch() {
  local url=$1 sum=${2:-} file answer
  if [[ -z $sum ]] && (( ! PLAN )) && [[ ${JIGS_ALLOW_UNVERIFIED:-} != 1 ]]; then
    say "⚠ The vendor publishes no checksum or signature for $url"
    say "  Only HTTPS vouches for it. (To accept without being asked: JIGS_ALLOW_UNVERIFIED=1.)"
    [[ -t 0 ]] || die "not downloading an unverified file"
    read -r -p '  Type yes to download it anyway: ' answer
    [[ $answer == yes ]] || die "stopped. Nothing was installed."
  fi
  file=$WORK/${3:-$(basename "${url%%\?*}")}
  run curl -fL --proto '=https' --tlsv1.2 --progress-bar -o "$file" "$url"
  (( PLAN )) && { [[ -n $sum ]] && say "  (then checks its SHA-256 against the vendor's: $sum)"; FETCHED=$file; return 0; }
  local got; got=$(sha256sum "$file" | cut -d' ' -f1)
  if [[ -n $sum ]]; then
    [[ $got == "$sum" ]] || die "checksum mismatch for $url: expected $sum, got $got. Nothing was installed."
    say "  SHA-256 matches the vendor's: $got"
  else
    say "  SHA-256 (the vendor publishes none to check against): $got"
  fi
  printf '%s  %s\n' "$got" "$url" >>"$WORK/jigs-x86.txt"
  FETCHED=$file
}

# unpack FILE: into the new app folder. Tarballs, .deb and .rpm packages are unpacked as plain archives (none of
# their install scripts run); an AppImage is unpacked by its own x86 runtime, through FEX.
unpack() {
  local file=$1 into=$WORK/app
  case $file in
    *.tar.gz|*.tgz|*.tar.xz|*.tar.bz2|*.tar) run tar -xf "$file" -C "$into" ;;
    *.rpm) run bsdtar -xf "$file" -C "$into" ;;
    *.deb)
      run bsdtar -xf "$file" -C "$WORK"
      run bsdtar -xf "$(ls "$WORK"/data.tar.* 2>/dev/null || echo "$WORK/data.tar.xz")" -C "$into" ;;
    *.AppImage)
      run chmod +x "$file"
      say "  $ (cd $into && $(fex_prefix)FEX $file --appimage-extract >/dev/null)"
      (( PLAN )) || (cd "$into" && $(fex_prefix) FEX "$file" --appimage-extract >/dev/null) ;;
    *.run) run sh "$file" --noexec --target "$into" ;;
    *) die "don't know how to unpack $file" ;;
  esac
}

# launcher NAME PROGRAM [ICON] [ARGS...]: PROGRAM is a path inside the app folder. An x86 program starts as
# `FEX PROGRAM`; a shell script (some vendors start their app from one) runs in FEX's x86 bash, so whatever it
# starts runs through FEX as well.
launcher() {
  local name=$1 program=$2 icon=${3:-application-x-executable}; shift 3 || shift $#
  local bin=$X86_HOME/bin/$ID start
  # The vendor may have renamed things: stop rather than write a launcher that can't start anything.
  (( PLAN )) || [[ -f $DIR/$program ]] || die "the download has no $program any more: this script needs updating (its files are in $DIR)"
  # Before the install (plan), the file isn't there yet: a .sh name means a script.
  local magic; magic=$(head -c4 "$DIR/$program" 2>/dev/null | od -An -c | tr -d ' ' || true)
  if [[ $magic == 177ELF || ( -z $magic && $program != *.sh ) ]]; then
    start="exec $(fex_prefix)FEX \"$DIR/$program\""
  else
    start="exec $(fex_prefix)FEXBash \"$DIR/$program\""
  fi
  (( $# )) && start+=" $*"
  local env=""
  (( GRAPHICAL )) && env="export FEX_ROOTFS=\"$ROOTFS\"   # x86 system files with graphics libraries"
  [[ $icon == /* || $icon != */* ]] || icon=$DIR/$icon
  say "  The launcher, $bin:"
  printf '    %s\n' "#!/bin/bash" "# $name through FEX-Emu; written by jigs x86/$ID.sh" ${env:+"$env"} "$start \"\$@\""
  say "  The menu entry, $APPS_DIR/jigs-x86-$ID.desktop: $name (x86)"
  (( PLAN )) && return 0
  mkdir -p "$X86_HOME/bin" "$APPS_DIR"
  printf '%s\n' "#!/bin/bash" "# $name through FEX-Emu; written by jigs x86/$ID.sh" ${env:+"$env"} "$start \"\$@\"" >"$bin"
  chmod +x "$bin"
  printf '%s\n' "[Desktop Entry]" "Type=Application" "Name=$name (x86)" "Comment=$name, run through FEX-Emu" \
    "Exec=$bin %U" "Icon=$icon" "Categories=${CATEGORIES:-Utility;}" >"$APPS_DIR/jigs-x86-$ID.desktop"
}

remove() {
  say "Removing $NAME (x86):"
  run rm -rf "$DIR" "$X86_HOME/bin/$ID" "$APPS_DIR/jigs-x86-$ID.desktop"
  # The shared x86 system image goes with the last app that uses it.
  if [[ -f $ROOTFS ]] && ! grep -qs FEX_ROOTFS "$X86_HOME"/bin/* 2>/dev/null; then
    say "No other x86 app uses the x86 system image any more:"
    run rm -rf "$X86_HOME/rootfs"
  fi
  say "Its settings in your home folder (for example ~/.config) are kept."
}

# The script's install_app runs in a fresh work folder; only when it finishes does the new copy replace the old.
main() {
  case $ACTION in
    remove) remove; return ;;
    install|plan) ;;
    *) die "usage: bash $0 [plan|remove]" ;;
  esac
  say "$NAME (x86), through FEX-Emu$( (( PLAN )) && echo ': what would run')"
  need_fex
  WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
  mkdir -p "$WORK/app"
  need_rootfs
  install_app
  (( PLAN )) && { write_launcher; return 0; }
  { echo "$NAME, installed $(date -Is) by jigs x86/$ID.sh. Downloads:"; cat "$WORK/jigs-x86.txt" 2>/dev/null; } >"$WORK/app/jigs-x86.txt"
  run rm -rf "$DIR"
  run mkdir -p "$X86_HOME"
  run mv "$WORK/app" "$DIR"
  write_launcher
  say "Done. Start it from the app menu, or run: $X86_HOME/bin/$ID"
}
