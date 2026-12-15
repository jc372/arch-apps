# hexagon-npu.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Hexagon NPU (Zenbook A16)"
SUMMARY="Lets programs use the A16's NPU, such as llama.cpp's Hexagon backend for local AI models: Qualcomm's FastRPC library and service, the A16 firmware with the NPU's DSP shells, access for your account, and a kernel driver fix so an interrupted NPU program doesn't leak memory until the next reboot. Only shown on the Zenbook A16."
CATEGORY="AI & agents"
FROM="arch-apps, with Omarchy's fastrpc and A16 firmware, and arch-minimal's driver fix (packages/fastrpc-reclaim-dkms)"
PACKAGES=(fastrpc)
# The driver fix is built by DKMS against the running kernel's headers, so those come too, with the tools to build it.
_kernel=$(pacman -Qqo "/usr/lib/modules/$(uname -r)/vmlinuz" 2>/dev/null || echo linux)
DEPENDS=(asus-zenbook-a16-firmware dkms "$_kernel-headers" base-devel git)
# arch-minimal's commit with the driver fix: git checks the files against it.
_fix_commit=a4146cbd21e8f8fe37a038b95a21d36d0be6f552
_fix_package=fastrpc-reclaim-dkms-7.3.6.1-1-any.pkg.tar.zst

for_this_machine() { device_tree_is asus,zenbook-a16-ux3607oa; }
is_installed() { pacman -Q fastrpc fastrpc-reclaim-dkms >/dev/null 2>&1; }

root_install() {
  local user=${SUDO_USER:-$(logname 2>/dev/null || id -un "${PKEXEC_UID:-0}")} home dir
  home=$(getent passwd "$user" | cut -d: -f6)
  say "Let your account open the NPU (the fastrpc group, from your next login):"
  run gpasswd -a "$user" fastrpc
  say "Build the driver fix as you, from arch-minimal at ${_fix_commit:0:7}, then install it; DKMS builds it for this kernel:"
  if [[ $PLAN == 1 ]]; then dir=/tmp/arch-apps-npu.XXXXXX; else dir=$(mktemp -d /tmp/arch-apps-npu.XXXXXX); fi
  run chown "$user" "$dir"
  run runuser -u "$user" -- git clone --quiet --filter=blob:none --no-checkout https://github.com/jc372/arch-minimal "$dir/src"
  run runuser -u "$user" -- git -C "$dir/src" checkout --quiet "$_fix_commit"
  run runuser -u "$user" -- env HOME="$home" PKGDEST="$dir" PKGEXT=.pkg.tar.zst makepkg --noconfirm -D "$dir/src/packages/fastrpc-reclaim-dkms"
  run pacman -U --needed --noconfirm "$dir/$_fix_package"
  [[ $PLAN == 1 ]] || rm -rf "$dir"
  say "The NPU's DSP shells come with asus-zenbook-a16-firmware 1.312.4500.0-6 or newer. With an older one, programs"
  say "can't start on the NPU (error 0x8000054f): update when [omarchy] has it."
}
user_install() {
  say "Restart the computer: the fixed driver, the NPU's permissions and its service (cdsprpcd) start with it."
  say "Shrew's GPU & NPU page then shows whether your apps can reach the NPU, and which ones are using it."
}
root_remove() {
  local user=${SUDO_USER:-$(logname 2>/dev/null || id -un "${PKEXEC_UID:-0}")}
  if pacman -Q fastrpc-reclaim-dkms >/dev/null 2>&1; then run pacman -Rns --noconfirm fastrpc-reclaim-dkms; fi
  run gpasswd -d "$user" fastrpc || true
}
