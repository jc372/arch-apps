#!/bin/bash
# Google Chrome (x86) through FEX-Emu. Google publishes no Linux ARM build. Native alternative: Chromium, which
# arch-minimal installs. Download: Google's current stable RPM (no separate checksum; its scripts don't run).
# Status: Not yet tested: the install steps are shared with the tested scripts, the app itself is untried.
ID=google-chrome NAME="Google Chrome" CATEGORIES="Network;WebBrowser;"
. "$(dirname "$0")/lib.sh"
install_app() {
  fetch "https://dl.google.com/linux/direct/google-chrome-stable_current_x86_64.rpm"
  unpack "$FETCHED"
}
write_launcher() { launcher "Google Chrome" opt/google/chrome/chrome opt/google/chrome/product_logo_128.png; }
main
