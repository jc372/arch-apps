# battery-saver.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Battery saver"
SUMMARY="For laptops with KDE Plasma: the built-in screen at 60 Hz instead of 120 (same picture, less power), the power saver profile whenever it runs on battery, dark mode (less power on OLED screens), and the Power widget, with its switch to stop charging at 80%."
CATEGORY="System"
FROM="jigs"
NEEDS=(agents-widget)   # Fixtures for Plasma: the Power widget and its charge limit switch
# A laptop: a battery that powers the computer (a mouse's or a keyboard's battery has scope Device).
for_this_machine() {
  local supply
  for supply in /sys/class/power_supply/*; do
    [[ $(cat "$supply/type" 2>/dev/null) == Battery && $(cat "$supply/scope" 2>/dev/null) != Device ]] && return 0
  done
  return 1
}
is_installed() {
  [[ $(kreadconfig6 --file powerdevilrc --group Battery --group Performance --key PowerProfile 2>/dev/null) == power-saver ]]
}
# Plasma's power management reads its settings again (it otherwise does at the next login).
powerdevil_reload() {
  run busctl --user call org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement \
    org.kde.Solid.PowerManagement reparseConfiguration
}
user_install() {
  say "The built-in screen at 60 Hz (Plasma keeps it; System Settings, Display can change it back):"
  run "$FILES/panel-refresh" 60
  say "The power saver profile while on battery (System Settings, Power Management, On Battery):"
  run kwriteconfig6 --file powerdevilrc --group Battery --group Performance --key PowerProfile power-saver
  powerdevil_reload
  say "Dark mode (Breeze Dark):"
  run plasma-apply-lookandfeel --apply org.kde.breezedark.desktop
  say "The Power widget: right-click the panel, Add Widgets, Power. Its 'Limit charging' switch stops charging at 80%."
}
user_remove() {
  say "The built-in screen back at its highest refresh rate:"
  run "$FILES/panel-refresh" max
  say "Plasma's default power profile on battery:"
  run kwriteconfig6 --file powerdevilrc --group Battery --group Performance --key PowerProfile --delete
  powerdevil_reload
  say "Light mode (Breeze), Plasma's default:"
  run plasma-apply-lookandfeel --apply org.kde.breeze.desktop
}
