# power-widget.sh: a jig; catalog/lib.sh explains the format.
NAME="Battery widget"
SUMMARY="A panel widget for KDE Plasma 6: battery charge, power draw with history, a charge limit switch and power modes."
CATEGORY="thinhammer tools"
FROM="jigs (thinhammer/fixtures)"
ORIGIN="GitHub: thinhammer/fixtures releases"
# The full Fixtures package holds this too.
is_installed() { pacman -Q fixtures-power >/dev/null 2>&1 || pacman -Q fixtures >/dev/null 2>&1; }
# With an older full package installed, upgrade that one: the two can't be installed together.
root_install() {
  if pacman -Q fixtures >/dev/null 2>&1; then release_package thinhammer/fixtures 'fixtures-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'
  else release_package thinhammer/fixtures 'fixtures-power-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; fi
}
root_remove() { if pacman -Q fixtures-power >/dev/null 2>&1; then run pacman -Rns --noconfirm fixtures-power; fi; }
user_install() { say "Add it to a panel: right-click the panel, Add Widgets, Power."; }
