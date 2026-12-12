# flathub.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Flatpak and Flathub"
SUMMARY="Thousands more apps from Flathub, each in its own sandbox. Discover and this app can then install from it."
CATEGORY="System"
FROM="Omarchy (omarchy-install-flatpak), CachyOS (package installer), Bazzite"
PACKAGES=(flatpak)
root_install() { run flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; }
