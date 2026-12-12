#!/bin/bash
# Zoom (x86, Qt) through FEX-Emu. Camera and screen sharing are the likeliest trouble. Native alternative: Zoom in
# the browser. Download: zoom.us's Linux tarball (no checksum).
# Status: Tested in a VM (2026-12-12): installs and its launcher runs; Zoom stops on libxcb-xtest.so.0, which FEX's Ubuntu image lacks. Needs work before it starts.
ID=zoom NAME=Zoom CATEGORIES="Network;VideoConference;"
. "$(dirname "$0")/lib.sh"
install_app() {
  fetch "https://zoom.us/client/latest/zoom_x86_64.tar.xz"
  unpack "$FETCHED"
}
write_launcher() { launcher Zoom zoom/ZoomLauncher; }
main
