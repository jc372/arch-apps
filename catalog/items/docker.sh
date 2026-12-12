# docker.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Docker"
SUMMARY="Run containers: databases and services for development, without installing them on the system."
CATEGORY="Development"
FROM="Omarchy (omarchy-install-docker-dbs), CachyOS"
PACKAGES=(docker docker-compose docker-buildx)
root_install() {
  run systemctl enable --now docker.socket
  run usermod -aG docker "${SUDO_USER:-$(logname 2>/dev/null || id -un "${PKEXEC_UID:-0}")}"
}
user_install() { say "Log out and back in once, so docker works without sudo."; }
