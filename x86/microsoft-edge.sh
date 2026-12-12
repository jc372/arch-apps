#!/bin/bash
# Microsoft Edge (x86) through FEX-Emu. Native alternative: Chromium. Download: the newest microsoft-edge-stable in
# Microsoft's Debian repository, checked against the SHA-256 that repository lists for it.
# Status: Not yet tested: the install steps are shared with the tested scripts, the app itself is untried.
ID=microsoft-edge NAME="Microsoft Edge" CATEGORIES="Network;WebBrowser;"
. "$(dirname "$0")/lib.sh"
REPO=https://packages.microsoft.com/repos/edge
install_app() {
  local entry file sum
  entry=$(curl -fsS --proto '=https' "$REPO/dists/stable/main/binary-amd64/Packages" \
    | awk '/^Package: microsoft-edge-stable$/{p=1} p&&/^Version:/{v=$2} p&&/^Filename:/{f=$2} p&&/^SHA256:/{s=$2} /^$/{if(p&&f)print v, f, s; p=0}' \
    | sort -V | tail -1)
  read -r _ file sum <<<"$entry"
  [[ -n $file ]] || die "Microsoft's repository lists no microsoft-edge-stable"
  fetch "$REPO/$file" "$sum"
  unpack "$FETCHED"
}
write_launcher() { launcher "Microsoft Edge" opt/microsoft/msedge/msedge opt/microsoft/msedge/product_logo_128.png; }
main
