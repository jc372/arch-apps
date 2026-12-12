# reset-keyrings.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Reset package keyrings"
SUMMARY="When updates fail with signature or key errors: rebuilds pacman's keyring from the installed keyring packages."
CATEGORY="Fixes"
FROM="CachyOS (CachyOS Hello: Reset keyrings)"
KIND=action
root_run() {
  run rm -rf /etc/pacman.d/gnupg
  run pacman-key --init
  local rings; rings=$(ls /usr/share/pacman/keyrings/*.gpg | xargs -n1 basename | sed 's/\.gpg$//' | paste -sd' ')
  # shellcheck disable=SC2086
  run pacman-key --populate $rings
}
