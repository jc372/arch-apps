# screensavers.sh: a jig; catalog/lib.sh explains the format.
NAME="Screensavers"
SUMMARY="Lock screens for KDE Plasma 6. Take a voyage through the creation of the universe or dive to the floor of the sea, and relive the classic days with modern versions of Flame, Starfield, Plasma, Lava Lamp, digital rain and the Game of Life."
CATEGORY="thinhammer tools"
FROM="jigs (thinhammer/fixtures)"
ORIGIN="GitHub: thinhammer/fixtures releases"
# The full Fixtures package holds this too.
is_installed() { pacman -Q fixtures-screensavers >/dev/null 2>&1 || [[ -d /usr/share/plasma/wallpapers/com.github.jc372.pixel-voyage ]]; }
# With an older full package installed, upgrade that one: the two can't be installed together.
root_install() {
  if pacman -Q fixtures >/dev/null 2>&1; then release_package thinhammer/fixtures 'fixtures-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'
  else release_package thinhammer/fixtures 'fixtures-screensavers-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; fi
}
root_remove() { if pacman -Q fixtures-screensavers >/dev/null 2>&1; then run pacman -Rns --noconfirm fixtures-screensavers; fi; }
user_install() { say "Click the Screensavers icon in the system tray to choose one, preview it and set the times."; }
