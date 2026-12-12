# retroarch.sh: a catalog item; catalog/lib.sh explains the format.
NAME="RetroArch"
SUMMARY="Classic console and arcade games through libretro cores."
CATEGORY="Emulators"
FROM="Omarchy (omarchy-install-gaming-retroarch), CachyOS"
PACKAGES=(retroarch retroarch-assets-xmb libretro-core-info)
FLATPAK=org.libretro.RetroArch
