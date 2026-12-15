# agents-widget.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Fixtures for Plasma"
SUMMARY="Panel widgets for KDE Plasma 6: Agents (your AI coding agents' usage and limits: Claude, Codex and others), Power (battery charge limit and power modes), Tailscale, and a Shrew tray icon."
CATEGORY="thinhammer tools"
FROM="jigs (thinhammer/fixtures)"
ORIGIN="GitHub: thinhammer/fixtures releases"
is_installed() { pacman -Q fixtures >/dev/null 2>&1 || pacman -Q jc372-widgets >/dev/null 2>&1; }
root_install() { release_package thinhammer/fixtures '(fixtures|jc372-widgets)-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; }
root_remove() { if pacman -Q fixtures >/dev/null 2>&1; then run pacman -Rns --noconfirm fixtures; elif pacman -Q jc372-widgets >/dev/null 2>&1; then run pacman -Rns --noconfirm jc372-widgets; fi; }
user_install() { say "Add them to a panel: right-click the panel, Add Widgets, then search for Agents, Power or Tailscale."; }
