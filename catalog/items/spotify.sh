# spotify.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Spotify"
CATEGORY="Media"
FROM="Popular on Linux"
FLATPAK=com.spotify.Client
SUMMARY="Spotify's app, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/spotify.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=spotify.sh ORIGIN="Download: Spotify's Debian repository, SHA-256 checked."
  SUMMARY="Spotify's app through FEX-Emu. Or open.spotify.com in the browser."
fi
