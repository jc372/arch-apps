# osu.sh: a catalog item; catalog/lib.sh explains the format.
NAME="osu!"
CATEGORY="Games"
FROM="Popular on Linux"
FLATPAK=sh.ppy.osu
SUMMARY="The rhythm game, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/osu.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=osu.sh ORIGIN="Download: github.com/ppy/osu releases."
  SUMMARY="The rhythm game through FEX-Emu; any stutter hurts timing."
fi
