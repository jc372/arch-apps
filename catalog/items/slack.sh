# slack.sh: a catalog item; catalog/lib.sh explains the format.
NAME="Slack"
CATEGORY="Communication"
FROM="Popular on Linux"
FLATPAK=com.slack.Slack
SUMMARY="Slack's app, from Flathub."
# On ARM, while Flathub has no ARM build: the x86 app through FEX-Emu, from a script you read and run yourself
# (x86/slack.sh). The app marks it x86.
if [[ $(uname -m) == aarch64 ]] && ! flathub_has "$FLATPAK"; then
  KIND=script SCRIPT=slack.sh ORIGIN="Download: slack.com's release."
  SUMMARY="Slack's app through FEX-Emu. Or Slack in the browser."
fi
