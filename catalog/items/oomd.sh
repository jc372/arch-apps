# oomd.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Freeze protection (systemd-oomd)"
SUMMARY="Stops the app using the most memory before the whole system freezes when memory runs out."
CATEGORY="System"
FROM="CachyOS (CachyOS Hello tweak)"
is_installed() { systemctl is-enabled systemd-oomd.service >/dev/null 2>&1; }
root_install() { run systemctl enable --now systemd-oomd.service; }
root_remove() { run systemctl disable --now systemd-oomd.service; }
