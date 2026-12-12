#!/bin/bash
# osu!lazer (x86, .NET) through FEX-Emu. Rhythm timing suffers from any stutter. Download: the AppImage from the
# latest release on github.com/ppy/osu (no checksum), unpacked by its own runtime through FEX.
# Status: Tested in a VM (2026-12-12): installs (the AppImage unpacks through FEX). Not yet started.
ID=osu NAME="osu!" CATEGORIES="Game;"
. "$(dirname "$0")/lib.sh"
install_app() {
  fetch "https://github.com/ppy/osu/releases/latest/download/osu.AppImage"
  unpack "$FETCHED"
}
write_launcher() { launcher "osu!" squashfs-root/AppRun squashfs-root/osu.png; }
main
