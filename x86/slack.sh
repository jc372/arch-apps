#!/bin/bash
# Slack (x86, Electron) through FEX-Emu. Native alternative: Slack in the browser. Download: the RPM Slack's own
# release API names (no checksum; the RPM's install scripts don't run).
# Status: Not yet tested: the install steps are shared with the tested scripts, the app itself is untried.
ID=slack NAME=Slack CATEGORIES="Network;InstantMessaging;"
. "$(dirname "$0")/lib.sh"
install_app() {
  local url
  url=$(curl -fsS --proto '=https' "https://slack.com/api/desktop.latestRelease?arch=x64&variant=rpm" \
    | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["download_url"])')
  fetch "$url"
  unpack "$FETCHED"
}
write_launcher() { launcher Slack usr/lib/slack/slack usr/share/pixmaps/slack.png; }
main
