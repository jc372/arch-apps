# sunshine.sh: a jig; catalog/lib.sh explains the format.
NAME="Sunshine"
SUMMARY="Stream this computer's screen and games to Moonlight on a TV, phone, tablet or another computer."
CATEGORY="Streaming"
FROM="Bazzite (ujust setup-sunshine), Omarchy (omarchy-install-service-sunshine)"
PACKAGES=(sunshine)
FLATPAK=dev.lizardbyte.app.Sunshine
PREFER=repos   # the Flatpak needs extra setup to capture the screen, which this jig doesn't do
# Installed means the package or app is there, and (from the repos) its service is set to start at login.
is_installed() {
  if [[ $(source_of) == pacman ]]; then
    pacman -Q sunshine >/dev/null 2>&1 && systemctl --user -q is-enabled app-dev.lizardbyte.app.Sunshine.service 2>/dev/null
  else flatpak info --system "$FLATPAK" >/dev/null 2>&1; fi
}
user_install() {
  # Decided by where it comes from, not by whether it's installed yet, so the review shows this step too.
  if [[ $(source_of) == pacman ]]; then
    say "Start Sunshine now and at every login:"
    # The unit's own name: "sunshine.service" is only an alias, which exists once the unit is enabled.
    run systemctl --user enable --now app-dev.lizardbyte.app.Sunshine.service
  fi
  say "Then open https://localhost:47990 to set a password and pair Moonlight."
}
user_remove() { if [[ $(source_of) == pacman ]]; then run systemctl --user disable --now app-dev.lizardbyte.app.Sunshine.service; fi; }
