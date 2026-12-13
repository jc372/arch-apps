# shrew.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Shrew"
SUMMARY="System monitor, plus a watch on the kernel log for the problems we have hit on the Zenbook A16: crashes, failed suspends, a stuck embedded-controller bus, and what ended the last boot."
CATEGORY="jc372's tools"
FROM="arch-apps (jc372/shrew)"
ORIGIN="GitHub: jc372/shrew releases"
is_installed() { pacman -Q shrew >/dev/null 2>&1; }
root_install() { release_package jc372/shrew 'shrew-[0-9.]+-[0-9]+-{arch}\.pkg\.tar\.zst'; }
root_remove() { run pacman -Rns --noconfirm shrew; }
