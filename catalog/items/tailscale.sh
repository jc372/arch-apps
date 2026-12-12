# tailscale.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Tailscale"
SUMMARY="A private network between your devices, anywhere: stream, share files and SSH as if you were at home."
CATEGORY="Network & sync"
FROM="Bazzite (ujust tailscale), Omarchy (omarchy-install-service-tailscale), CachyOS"
PACKAGES=(tailscale)
root_install() { run systemctl enable --now tailscaled; }
root_remove() { run systemctl disable --now tailscaled; }
user_install() { say "Sign in: sudo tailscale up  (it prints a link to open)"; }
