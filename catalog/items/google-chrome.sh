# google-chrome.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Google Chrome"
CATEGORY="Browsers"
FROM="Popular on Linux"
FLATPAK=com.google.Chrome
SUMMARY="Google's browser, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/google-chrome.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=google-chrome.sh ORIGIN="Download: dl.google.com."
  SUMMARY="Chrome through FEX-Emu: there's no Linux ARM build on Flathub. Chromium is native."
fi
