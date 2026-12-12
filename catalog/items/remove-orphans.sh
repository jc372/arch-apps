# remove-orphans.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Remove unneeded packages"
SUMMARY="Removes packages that were installed as dependencies and that nothing needs any more."
CATEGORY="Fixes"
FROM="CachyOS (CachyOS Hello: Remove orphans)"
KIND=action
root_run() {
  local orphans; orphans=$(pacman -Qdtq || true)
  [[ -n $orphans ]] || { say "No unneeded packages."; return 0; }
  say "Unneeded: $(echo $orphans)"
  # shellcheck disable=SC2086
  run pacman -Rns --noconfirm $orphans
}
