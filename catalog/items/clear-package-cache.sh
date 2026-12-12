# clear-package-cache.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Clear old downloaded packages"
SUMMARY="Frees disk space by keeping only the two newest downloaded versions of each package (paccache)."
CATEGORY="Fixes"
FROM="CachyOS (CachyOS Hello: Clear package cache)"
KIND=action
root_run() {
  pacman -Q pacman-contrib >/dev/null 2>&1 || run pacman -Syu --needed --noconfirm pacman-contrib
  run paccache -rk2
  run paccache -ruk0
}
