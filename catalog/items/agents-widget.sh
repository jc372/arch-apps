# agents-widget.sh: a jig; catalog/lib.sh explains the format.
NAME="Fixtures for Plasma"
SUMMARY="Everything in one: the Agents, Power and Tailscale panel widgets for KDE Plasma 6, and the screensavers."
CATEGORY="thinhammer tools"
FROM="jigs (thinhammer/fixtures)"
ORIGIN="GitHub: thinhammer/fixtures releases"
is_installed() { pacman -Q fixtures >/dev/null 2>&1 || pacman -Q jc372-widgets >/dev/null 2>&1; }
# The single-item packages hold the same files, so they go first.
root_install() { local p; for p in fixtures-agents fixtures-power fixtures-screensavers; do if pacman -Q $p >/dev/null 2>&1; then run pacman -R --noconfirm $p; fi; done; release_package thinhammer/fixtures '(fixtures|jc372-widgets)-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; }
root_remove() { if pacman -Q fixtures >/dev/null 2>&1; then run pacman -Rns --noconfirm fixtures; elif pacman -Q jc372-widgets >/dev/null 2>&1; then run pacman -Rns --noconfirm jc372-widgets; fi; }
user_install() { say "Add them to a panel: right-click the panel, Add Widgets, then search for Agents, Power or Tailscale."; }
