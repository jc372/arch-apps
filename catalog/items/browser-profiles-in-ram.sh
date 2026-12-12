# browser-profiles-in-ram.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Browser profiles in memory"
SUMMARY="Keeps browser profiles in RAM and syncs them to disk regularly: faster browsers, less SSD wear."
CATEGORY="System"
FROM="CachyOS (CachyOS Hello tweak: profile-sync-daemon)"
PACKAGES=(profile-sync-daemon)
user_install() { run systemctl --user enable --now psd.service; }
user_remove() { run systemctl --user disable --now psd.service; }
