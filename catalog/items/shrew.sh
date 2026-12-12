# shrew.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Shrew"
SUMMARY="A system monitor: CPU, GPU, memory, disks, network and Wi-Fi signal, and a kernel page that flags trouble."
CATEGORY="Your tools"
FROM="arch-apps (jc372/shrew)"
ORIGIN="GitHub: jc372/shrew releases"
is_installed() { pacman -Q shrew >/dev/null 2>&1; }
root_install() { release_package jc372/shrew 'shrew-[0-9.]+-[0-9]+-{arch}\.pkg\.tar\.zst'; }
root_remove() { run pacman -Rns --noconfirm shrew; }
