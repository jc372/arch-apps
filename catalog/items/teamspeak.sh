# teamspeak.sh: a catalog item; catalog/lib.sh explains the format.
NAME="TeamSpeak 3"
CATEGORY="Communication"
FROM="Popular on Linux"
FLATPAK=com.teamspeak.TeamSpeak3
SUMMARY="TeamSpeak's client, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/teamspeak.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=teamspeak.sh ORIGIN="Download: teamspeak.com, SHA-256 checked."
  SUMMARY="TeamSpeak's client through FEX-Emu."
fi
