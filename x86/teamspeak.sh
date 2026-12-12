#!/bin/bash
# TeamSpeak 3 (x86, Qt) through FEX-Emu. Download: the Linux .run archive TeamSpeak's version list names, checked
# against the SHA-256 that list gives. It's unpacked without running its setup.
# Status: Not yet tested: the install steps are shared with the tested scripts, the app itself is untried.
ID=teamspeak NAME="TeamSpeak 3" CATEGORIES="Network;Chat;"
. "$(dirname "$0")/lib.sh"
install_app() {
  local url sum
  read -r url sum < <(curl -fsS --proto '=https' https://www.teamspeak.com/versions/client.json \
    | python3 -I -c 'import json,sys; d=json.load(sys.stdin)["linux"]["x86_64"]; print(d["mirrors"]["teamspeak.com"], d["checksum"])')
  fetch "$url" "$sum"
  unpack "$FETCHED"
}
write_launcher() { launcher "TeamSpeak 3" ts3client_runscript.sh; }
main
