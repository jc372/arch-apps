# minecraft-launcher.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Minecraft Launcher"
CATEGORY="Games"
FROM="Popular on Linux"
FLATPAK=com.mojang.Minecraft
SUMMARY="Mojang's launcher, from Flathub. Prism Launcher (in Gaming) is an open alternative."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/minecraft-launcher.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=minecraft-launcher.sh ORIGIN="Download: launcher.mojang.com."
  SUMMARY="Mojang's launcher through FEX-Emu. Prism Launcher (in Gaming) runs Minecraft natively and is the better choice."
fi
