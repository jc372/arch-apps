# steamcmd.sh: a catalog item; catalog/lib.sh explains the format. KIND=script: the app only links to the script.
NAME="SteamCMD"
SUMMARY="Valve's command-line Steam client through FEX-Emu, for game servers and downloads."
CATEGORY="Gaming"
FROM="Popular on Linux"
KIND=script
SCRIPT=steamcmd.sh
ORIGIN="Download: Valve's CDN."
# On x86 machines, SteamCMD comes from the AUR (steamcmd); this script is for ARM.
for_this_machine() { [[ $(uname -m) == aarch64 ]]; }
