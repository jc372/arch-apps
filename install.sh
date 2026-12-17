#!/bin/bash
# Builds and installs Jigs on any Linux distribution, from this checkout. Read it, then run it:
#
#   bash install.sh             the jigs command and its window
#   bash install.sh --no-gui    the command only (no Qt needed)
#
# It asks for your password only for the last step, which copies the built files to /usr/local (PREFIX= changes
# that). It installs no packages: if something is missing it says what, and stops.
# On Arch, use the package instead: cd packaging && makepkg -si
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
prefix=${PREFIX:-/usr/local}
gui=ON
case ${1:-} in --no-gui) gui=OFF ;; '') ;; *) echo "usage: bash install.sh [--no-gui]" >&2; exit 2 ;; esac

missing=()
for tool in bash curl git ssh-keygen python3 cmake; do command -v "$tool" >/dev/null || missing+=("$tool"); done
if (( ${#missing[@]} )); then
  echo "Install these first, with your distribution's package manager: ${missing[*]}" >&2
  echo "(ssh-keygen is in openssh or openssh-client.)" >&2
  exit 1
fi

build=$(mktemp -d); trap 'rm -rf "$build"' EXIT
if ! cmake -S "$here" -B "$build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" \
      -DJIGS_GUI=$gui -DJIGS_WELCOME=OFF; then
  echo >&2
  [[ $gui == OFF ]] || echo "The window needs Qt 6.8 or newer (Qt Quick and Quick Controls, with their development files)." >&2
  [[ $gui == OFF ]] || echo "If your distribution's Qt is older: bash install.sh --no-gui" >&2
  exit 1
fi
cmake --build "$build"
if [[ -n ${DESTDIR:-} ]]; then cmake --install "$build"
else echo "Copy Jigs to $prefix:"; sudo cmake --install "$build"; fi
echo "Installed. Try: jigs list"
