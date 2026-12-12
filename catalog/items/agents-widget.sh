# agents-widget.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Agents widget"
SUMMARY="A Plasma panel widget showing your AI coding agents' usage and limits (Claude, Codex and others)."
CATEGORY="Your tools"
FROM="arch-apps (jc372/widgets)"
ORIGIN="GitHub: jc372/widgets releases"
is_installed() { pacman -Q jc372-widgets >/dev/null 2>&1; }
root_install() { release_package jc372/widgets 'jc372-widgets-[0-9.]+-[0-9]+-any\.pkg\.tar\.zst'; }
root_remove() { run pacman -Rns --noconfirm jc372-widgets; }
user_install() { say "Add it to a panel: right-click the panel, Add Widgets, then search for Agents."; }
