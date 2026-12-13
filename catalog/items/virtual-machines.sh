# virtual-machines.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Virtual machines"
SUMMARY="Virtual Machine Manager: run other operating systems in a window, at full speed with KVM. On ARM laptops that means ARM systems, such as Windows 11 on ARM and ARM Linux; x86 systems can't run there."
CATEGORY="System"
FROM="arch-apps, following the Arch Wiki (libvirt, virt-manager)"
PACKAGES=(virt-manager qemu-desktop libvirt dnsmasq swtpm)
# UEFI firmware the guests boot with, and the firewall tool libvirt's network uses. On ARM the firmware comes from
# [omarchy]: Arch Linux ARM doesn't package it.
case $(uname -m) in
  aarch64) DEPENDS=(edk2-aarch64 nftables) ;;
  *)       DEPENDS=(edk2-ovmf nftables) ;;
esac
root_install() {
  local user=${SUDO_USER:-$(logname 2>/dev/null || id -un "${PKEXEC_UID:-0}")}
  run systemctl enable --now libvirtd.service
  # In the libvirt group, Virtual Machine Manager connects to the system's VMs without asking for a password.
  run usermod -aG libvirt "$user"
  # The NAT network new VMs use, started now and at every boot.
  run virsh -c qemu:///system net-autostart default
  virsh -c qemu:///system net-info default 2>/dev/null | grep -q '^Active: *yes' || run virsh -c qemu:///system net-start default
}
user_install() { say "Log out and back in once, so Virtual Machine Manager connects without asking for a password."; }
root_remove() {
  run systemctl disable --now libvirtd.service libvirtd.socket libvirtd-ro.socket libvirtd-admin.socket || true
}
