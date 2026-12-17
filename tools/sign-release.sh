#!/bin/bash
# Signs a release's SHA256SUMS so Jigs will install from it:
#
#   tools/sign-release.sh path/to/SHA256SUMS [KEY]        KEY defaults to ~/.ssh/arch-apps-catalog
#
# Writes SHA256SUMS.sig next to it. Upload both to the GitHub release. Signs on your computer: the private key never
# goes to CI.
set -euo pipefail
sums=${1:?usage: tools/sign-release.sh SHA256SUMS [KEY]}
key=${2:-$HOME/.ssh/arch-apps-catalog}
[[ $(basename "$sums") == SHA256SUMS && -f $sums ]] || { echo "not a SHA256SUMS file: $sums" >&2; exit 1; }
[[ -f $key ]] || { echo "no key at $key" >&2; exit 1; }
rm -f "$sums.sig"
ssh-keygen -Y sign -f "$key" -n jigs-release "$sums"
here=$(cd "$(dirname "$0")" && pwd)
ssh-keygen -Y verify -f "$here/../data/release-signers" -I jigs-release -n jigs-release -s "$sums.sig" <"$sums" \
  || { rm -f "$sums.sig"; echo "that key isn't in data/release-signers: Jigs would refuse this release" >&2; exit 1; }
echo "Upload $sums and $sums.sig to the release."
