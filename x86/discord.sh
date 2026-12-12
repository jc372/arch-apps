#!/bin/bash
# Discord's own app (x86, Electron) through FEX-Emu. Native alternative: Vesktop in Apps & Helpers (an open Discord
# client with an ARM build), or discord.com in the browser. Download: discord.com's Linux tarball (no checksum).
# Status: Tested in a VM (2026-12-12): installs, and its updater downloads Discord through FEX; Discord itself then crashed at start in the VM (no GPU there). Not yet tried on a Snapdragon laptop.
ID=discord NAME=Discord CATEGORIES="Network;InstantMessaging;"
. "$(dirname "$0")/lib.sh"
install_app() {
  fetch "https://discord.com/api/download?platform=linux&format=tar.gz" "" discord.tar.gz
  unpack "$FETCHED"
}
write_launcher() { launcher Discord Discord/discord Discord/discord.png; }
main
