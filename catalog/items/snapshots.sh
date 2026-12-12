# snapshots.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Snapshots before every update"
SUMMARY="Btrfs snapshots of the system before each update, bootable from Limine's menu if an update goes wrong, and Btrfs Assistant to browse and restore them."
CATEGORY="System"
FROM="Omarchy (snapper + limine-snapper-sync), CachyOS (btrfs-assistant)"
PACKAGES=(snapper snap-pac limine-snapper-sync btrfs-assistant)
is_installed() { pacman -Q snapper limine-snapper-sync >/dev/null 2>&1 && [[ -f /etc/snapper/configs/root ]]; }
root_install() {
  [[ $(findmnt -no FSTYPE /) == btrfs ]] || { say "The system isn't on btrfs: snapshots need it."; return 1; }
  [[ -f /etc/snapper/configs/root ]] || run snapper -c root create-config /
  run systemctl enable --now limine-snapper-sync.service
}
