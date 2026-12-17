#!/usr/bin/env python3
"""Checks every jig and x86 script before review: tools/check-catalog.py [REPO]. Exit 1 if anything is refused.

It catches the common ways a script weakens a system. It is not a sandbox and doesn't replace reading the change.
"""
import re, subprocess, sys
from pathlib import Path

root = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)

# (pattern, why it's refused), for jigs, x86 scripts and helper files.
NEVER = [
    (r"\b(curl|wget)\b[^\n|]*\|\s*(sudo\s+)?(ba|z|da)?sh\b", "pipes a download into a shell"),
    (r"\b(ba)?sh\s+(-c\s+)?[\"']?\$\(\s*(curl|wget)\b", "runs a download as a script"),
    (r"(^|[;&|]\s*|\brun\s+)eval\s", "eval hides what runs"),
    (r"--nogpgcheck|--no-gpg-verify|--allow-unauthenticated|--nodigest|--nosignature|--skippgpcheck|--skipinteg|--allow-untrusted",
     "turns off signature or checksum checks"),
    (r"gpgcheck\s*=\s*0|trusted\s*=\s*yes|SigLevel\s*=.*(Never|TrustAll)", "trusts unsigned packages"),
    (r"\bcurl\b[^\n]*\s(-[a-zA-Z]*k[a-zA-Z]*|--insecure)\b|--no-check-certificate", "skips TLS certificate checks"),
    (r"\bhttp://(?!localhost|127\.0\.0\.1)", "plain HTTP"),
    (r"--break-system-packages", "writes into the system's Python"),
    (r"chmod\s+(-R\s+)?[0-7]?777\b", "world-writable files"),
]
# Only in jigs, which run from the app, some as root.
JIGS_ONLY = [
    (r"\b(curl|wget)\b", "downloads by hand: use release_package or a package repo"),
    (r"\b(pacman-key|apt-key|rpm\s+--import)\b|add-apt-repository|/etc/pacman\.conf|/etc/apt/sources|/etc/yum\.repos\.d",
     "adds a repo or a signing key"),
    (r"\bflatpak\s+remote-add\b(?![^\n]*https://dl\.flathub\.org/repo/flathub\.flatpakrepo)", "adds a Flatpak remote"),
]
# Exceptions live here, not in the jig, so allowing one is its own change for a maintainer to read.
ALLOWED = {("catalog/items/reset-keyrings.sh", "adds a repo or a signing key")}   # it rebuilds pacman's keyring
REQUIRED = ["NAME", "SUMMARY", "CATEGORY", "FROM"]

problems = []
def code_lines(path):
    for number, line in enumerate(path.read_text().split("\n"), 1):
        stripped = line.strip()
        if stripped and not stripped.startswith("#"):
            yield number, line

def check(path, rules):
    for number, line in code_lines(path):
        for pattern, why in rules:
            # A /etc/pacman.conf mention in words shown to the user isn't a change to it.
            if re.search(pattern, line) and not re.match(r"\s*(say|SUMMARY=|printf)\b", line):
                if (str(path.relative_to(root)), why) not in ALLOWED:
                    problems.append(f"{path.relative_to(root)}:{number}: {why}")

items = sorted((root / "catalog/items").glob("*.sh"))
if not items:
    sys.exit(f"no jigs in {root}/catalog/items")
for item in items:
    text = item.read_text()
    check(item, NEVER + JIGS_ONLY)
    for key in REQUIRED:
        if not re.search(rf"^\s*{key}=", text, re.M):
            problems.append(f"{item.relative_to(root)}: has no {key}")
    # A source build has to name the exact commit, so what was reviewed is what gets built.
    if re.search(r"\bgit\b.*\bclone\b", text) and not (
            re.search(r"=[0-9a-f]{40}\b", text) and re.search(r"\bgit\b.*\bcheckout\b", text)):
        problems.append(f"{item.relative_to(root)}: clones without checking out a pinned 40-character commit")
for path in sorted((root / "x86").glob("*.sh")) + sorted((root / "catalog/files").glob("*")):
    if path.is_file() and not path.name.startswith("LICENSE"):
        check(path, NEVER)
for path in items + [root / "catalog/lib.sh", root / "bin/jigs", root / "install.sh"] + sorted((root / "x86").glob("*.sh")):
    if path.exists() and subprocess.run(["bash", "-n", str(path)], capture_output=True).returncode:
        problems.append(f"{path.relative_to(root)}: bash can't parse it")

print("\n".join(problems) if problems else f"{len(items)} jigs checked: nothing refused.")
sys.exit(1 if problems else 0)
