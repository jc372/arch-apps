#!/bin/bash
# Spotify (x86, CEF) through FEX-Emu. Native alternative: open.spotify.com in the browser. Download: the newest
# spotify-client in Spotify's Debian repository, checked against the SHA-256 that repository lists for it.
# Status: Not yet tested: the install steps are shared with the tested scripts, the app itself is untried.
ID=spotify NAME=Spotify CATEGORIES="Audio;Music;Player;"
. "$(dirname "$0")/lib.sh"
REPO=https://repository.spotify.com
install_app() {
  local entry file sum
  entry=$(curl -fsS --proto '=https' "$REPO/dists/stable/non-free/binary-amd64/Packages" \
    | awk '/^Package: spotify-client$/{p=1} p&&/^Version:/{v=$2} p&&/^Filename:/{f=$2} p&&/^SHA256:/{s=$2} /^$/{if(p&&f)print v, f, s; p=0}' \
    | sort -V | tail -1)
  read -r _ file sum <<<"$entry"
  [[ -n $file ]] || die "Spotify's repository lists no spotify-client"
  fetch "$REPO/$file" "$sum"
  unpack "$FETCHED"
}
write_launcher() { launcher Spotify usr/share/spotify/spotify usr/share/spotify/icons/spotify-linux-128.png; }
main
