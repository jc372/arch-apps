#!/bin/bash
# Mojang's official Minecraft launcher (x86) through FEX-Emu. Better on ARM: Prism Launcher in Apps & Helpers, which
# runs Minecraft Java natively. Download: Mojang's Linux tarball (no checksum).
# Status: Not yet tested: the install steps are shared with the tested scripts, the app itself is untried.
ID=minecraft-launcher NAME="Minecraft Launcher" CATEGORIES="Game;"
. "$(dirname "$0")/lib.sh"
install_app() {
  fetch "https://launcher.mojang.com/download/Minecraft.tar.gz"
  unpack "$FETCHED"
}
write_launcher() { launcher "Minecraft Launcher" minecraft-launcher/minecraft-launcher; }
main
