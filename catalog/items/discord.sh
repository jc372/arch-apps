# discord.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Discord"
CATEGORY="Communication"
FROM="Popular on Linux"
FLATPAK=com.discordapp.Discord
SUMMARY="Discord's own app, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/discord.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=discord.sh ORIGIN="Download: discord.com."
  SUMMARY="Discord's own app through FEX-Emu. Vesktop (in Communication) is the native alternative."
fi
