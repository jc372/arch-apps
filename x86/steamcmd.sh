#!/bin/bash
# SteamCMD (32-bit x86), Valve's command-line Steam client, through FEX-Emu. Download: Valve's tarball (no checksum).
# Run it from a terminal: ~/.local/share/arch-apps/x86/bin/steamcmd +login anonymous +quit
# Status: Tested in a VM (2026-12-12): installs and runs; it updated itself and loaded the Steam API.
ID=steamcmd NAME=SteamCMD CATEGORIES="Game;" GRAPHICAL=0
. "$(dirname "$0")/lib.sh"
install_app() {
  fetch "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz"
  unpack "$FETCHED"
}
write_launcher() { launcher SteamCMD steamcmd.sh; }
main
