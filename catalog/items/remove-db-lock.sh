# remove-db-lock.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Remove pacman's lock"
SUMMARY="When pacman says 'unable to lock database' after an interrupted update: removes the lock, only if no pacman is running."
CATEGORY="Fixes"
FROM="CachyOS (CachyOS Hello: Remove db lock)"
KIND=action
root_run() {
  if pgrep -x pacman >/dev/null; then say "pacman is running right now: leaving its lock alone."; return 1; fi
  run rm -f /var/lib/pacman/db.lck
}
