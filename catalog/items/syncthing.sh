# syncthing.sh: a jig; catalog/lib.sh explains the format.
NAME="Syncthing"
SUMMARY="Keep folders in sync between your devices, without a cloud."
CATEGORY="Network & sync"
FROM="Bazzite (instead of Resilio Sync)"
PACKAGES=(syncthing)
PACKAGES_apt=(syncthing) PACKAGES_dnf=(syncthing) PACKAGES_zypper=(syncthing)
