# mise.sh: a catalog item; catalog/lib.sh explains the format.
NAME="mise"
SUMMARY="Installs and switches versions of Node, Python, Ruby, Go, Rust and more, per project."
CATEGORY="Development"
FROM="Omarchy (omarchy-install-dev-env)"
PACKAGES=(mise)
user_install() {
  grep -q 'mise activate' "$HOME/.bashrc" 2>/dev/null && return
  say "Turn mise on in new terminals:"
  run sh -c 'echo "eval \"\$(mise activate bash)\"" >> "$HOME/.bashrc"'
  say "Then, for example: mise use --global node@lts"
}
