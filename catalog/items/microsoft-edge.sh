# microsoft-edge.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Microsoft Edge"
CATEGORY="Browsers"
FROM="Popular on Linux"
FLATPAK=com.microsoft.Edge
SUMMARY="Microsoft's browser, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/microsoft-edge.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=microsoft-edge.sh ORIGIN="Download: Microsoft's Debian repository, SHA-256 checked."
  SUMMARY="Edge through FEX-Emu. Chromium is native."
fi
