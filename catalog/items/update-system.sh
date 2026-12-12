# update-system.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Update everything"
SUMMARY="Update all packages from every repo at once (pacman -Syu), then Flatpak apps if Flatpak is installed."
CATEGORY="Fixes"
FROM="CachyOS (CachyOS Hello: System update), Bazzite (ujust update)"
KIND=action
root_run() {
  run pacman -Syu --noconfirm
  if command -v flatpak >/dev/null; then run flatpak update --system --noninteractive; fi
}
