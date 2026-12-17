# agents.sh: a jig; catalog/lib.sh explains the format.
NAME="AI agents widget"
SUMMARY="A panel widget for KDE Plasma 6 showing your AI coding agents' usage and limits: Claude, Codex and others."
CATEGORY="thinhammer tools"
FROM="jigs (thinhammer/fixtures)"
ORIGIN="GitHub: thinhammer/fixtures releases"
# The full Fixtures package holds this too.
is_installed() { pacman -Q fixtures-agents >/dev/null 2>&1 || pacman -Q fixtures >/dev/null 2>&1; }
# With an older full package installed, upgrade that one: the two can't be installed together.
root_install() {
  if pacman -Q fixtures >/dev/null 2>&1; then release_package thinhammer/fixtures 'fixtures-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'
  else release_package thinhammer/fixtures 'fixtures-agents-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; fi
}
root_remove() { if pacman -Q fixtures-agents >/dev/null 2>&1; then run pacman -Rns --noconfirm fixtures-agents; fi; }
user_install() { say "Add it to a panel: right-click the panel, Add Widgets, Agents."; }
