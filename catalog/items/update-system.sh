# update-system.sh: a jig; catalog/lib.sh explains the format.
NAME="Update everything"
SUMMARY="Update all packages from every repo at once with the system's own tool, then Flatpak apps if Flatpak is installed."
CATEGORY="Fixes"
FROM="CachyOS (CachyOS Hello: System update), Bazzite (ujust update)"
KIND=action
ANYDISTRO=1
root_run() {
  case $PM in
    pacman) run pacman -Syu --noconfirm ;;
    apt) run apt-get update; run env DEBIAN_FRONTEND=noninteractive apt-get dist-upgrade -y ;;
    dnf) run dnf upgrade -y '--setopt=*.gpgcheck=1' ;;
    zypper) if [[ $(os_field ID) == *tumbleweed* ]]; then run zypper --non-interactive dup; else run zypper --non-interactive update; fi ;;
  esac
  if command -v flatpak >/dev/null; then run flatpak update --system --noninteractive; fi
}
