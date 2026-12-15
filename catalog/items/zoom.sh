# zoom.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Zoom"
CATEGORY="Communication"
FROM="Popular on Linux"
FLATPAK=us.zoom.Zoom
SUMMARY="Zoom's app, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/zoom.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=zoom.sh ORIGIN="Download: zoom.us."
  SUMMARY="Zoom's app through FEX-Emu; camera and screen sharing may struggle. Or Zoom in the browser."
fi
