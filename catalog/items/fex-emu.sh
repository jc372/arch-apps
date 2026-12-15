# fex-emu.sh: a catalog item; catalog/lib.sh explains the format.
NAME="FEX-Emu"
SUMMARY="Runs x86 Linux programs on ARM, with its x86 system files (about 1.2 GB). Needed by the apps marked x86. Steam on ARM brings its own."
CATEGORY="System"
FROM="Omarchy (aarch64 packages)"
PACKAGES=(fex-emu)
# x86 programs run natively on x86 machines.
for_this_machine() { [[ $(uname -m) == aarch64 ]]; }
