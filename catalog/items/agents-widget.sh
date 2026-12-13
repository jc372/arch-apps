# agents-widget.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Widgets for Plasma"
SUMMARY="Panel widgets for KDE Plasma 6: Agents (your AI coding agents' usage and limits: Claude, Codex and others), Power (battery charge limit and power modes), Tailscale, and a Shrew tray icon."
CATEGORY="jc372's tools"
FROM="arch-apps (jc372/widgets)"
ORIGIN="GitHub: jc372/widgets releases"
is_installed() { pacman -Q jc372-widgets >/dev/null 2>&1; }
root_install() { release_package jc372/widgets 'jc372-widgets-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; }
root_remove() { run pacman -Rns --noconfirm jc372-widgets; }
user_install() { say "Add them to a panel: right-click the panel, Add Widgets, then search for Agents, Power or Tailscale."; }
