# sunshine-virtual-monitor.sh: a jig; catalog/lib.sh explains the format.
NAME="Virtual monitor for Sunshine"
SUMMARY="When Moonlight connects, stream a virtual screen at the client's resolution and refresh rate, with this laptop's own screens turned off; they come back when it disconnects. KDE Plasma."
CATEGORY="Streaming"
FROM="Bazzite (ujust setup-sunshine virtual-monitor, sunshine-start-vmon)"
DEPENDS=(krfb jq)   # the virtual screen, and reading Plasma's screen list
DEPENDS_apt=(krfb jq) DEPENDS_dnf=(krfb jq) DEPENDS_zypper=(krfb jq)
NEEDS=(sunshine)
is_installed() { [[ -x $HOME/.local/bin/sunshine-start-vmon ]] && grep -q '"Virtual Monitor"' "$(sunshine_apps)" 2>/dev/null; }
sunshine_apps() {
  if [[ -d $HOME/.var/app/dev.lizardbyte.app.Sunshine ]]; then echo "$HOME/.var/app/dev.lizardbyte.app.Sunshine/config/sunshine/apps.json"
  else echo "$HOME/.config/sunshine/apps.json"; fi
}
user_install() {
  say "The start and stop scripts (Bazzite's, for Plasma: krfb-virtualmonitor makes the screen, kscreen-doctor switches):"
  run install -Dm755 "$FILES/sunshine-start-vmon" "$HOME/.local/bin/sunshine-start-vmon"
  run install -Dm755 "$FILES/sunshine-stop-vmon" "$HOME/.local/bin/sunshine-stop-vmon"
  say "Add 'Virtual Monitor' to Sunshine's apps (Moonlight shows it next to Desktop):"
  run python3 -I "$FILES/sunshine-add-app.py" "$(sunshine_apps)" "$HOME/.local/bin"
}
user_remove() {
  run python3 -I "$FILES/sunshine-add-app.py" --remove "$(sunshine_apps)"
  run rm -f "$HOME/.local/bin/sunshine-start-vmon" "$HOME/.local/bin/sunshine-stop-vmon"
}
