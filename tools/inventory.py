#!/usr/bin/env python3
"""Writes docs/SOURCES.md: everything CachyOS, Omarchy and Bazzite offer to install, and what of it runs on Arch Linux ARM.

  tools/inventory.py PACMAN_CONF DBPATH [CACHYOS_PKGLIST]

PACMAN_CONF and DBPATH name an aarch64 pacman setup with synced databases ([omarchy], [core], [extra], [alarm]),
such as arch-minimal's build/pacman.conf and build/root/var/lib/pacman. CACHYOS_PKGLIST is pkglist.yaml from
CachyOS/packageinstaller; without it that section is left out.

Each package is looked up, in order: the repos (pacman -Sp, for aarch64), the AUR (its own "arch" field says
whether the package is declared for aarch64), Flathub (an ARM build of the app id given here, or of an app whose id
ends in the package's name). The items and their packages are written by hand below, from each project's sources.
"""
import json, subprocess, sys, urllib.parse, urllib.request

CONF, DB = sys.argv[1], sys.argv[2]
PKGLIST = sys.argv[3] if len(sys.argv) > 3 else None

def http_json(url, data=None):
    try:
        req = urllib.request.Request(url, data=json.dumps(data).encode() if data else None,
                                     headers={"Content-Type": "application/json", "User-Agent": "arch-apps-inventory"})
        with urllib.request.urlopen(req, timeout=20) as r:
            return json.load(r)
    except Exception:
        return None

repo_cache = {}
def repo(pkg):
    if pkg not in repo_cache:
        out = subprocess.run(["pacman", "--config", CONF, "--dbpath", DB, "-Sp", "--print-format", "%r %n", pkg],
                             capture_output=True, text=True)
        # The package asked for comes last, after what it needs; it may be another package that provides it.
        lines = out.stdout.splitlines()
        repo_cache[pkg] = lines[-1].split(" ")[0] if out.returncode == 0 and lines else None
    return repo_cache[pkg]

aur_cache = {}
def aur(pkgs):
    todo = [p for p in pkgs if p not in aur_cache]
    for i in range(0, len(todo), 100):
        chunk = todo[i:i + 100]
        q = "&".join("arg[]=" + urllib.parse.quote(p) for p in chunk)
        res = http_json("https://aur.archlinux.org/rpc/v5/info?" + q) or {}
        found = {r["Name"]: r for r in res.get("results", [])}
        for p in chunk:
            aur_cache[p] = found.get(p)

flathub_cache = {}
def flathub(app_id):
    if app_id not in flathub_cache:
        d = http_json(f"https://flathub.org/api/v2/summary/{app_id}") or {}
        flathub_cache[app_id] = d.get("arches") or []
    return flathub_cache[app_id]

# Flathub ids that don't end in the package's name.
FLATHUB_IDS = {
    "heroic-games-launcher": "com.heroicgameslauncher.hgl", "element-desktop": "im.riot.Riot",
    "joplin": "net.cozic.joplin_desktop", "librewolf": "io.gitlab.librewolf-community", "vscodium": "com.vscodium.codium",
    "handbrake": "fr.handbrake.ghb", "blender": "org.blender.Blender", "protonup-qt": "net.davidotek.pupgui2",
    "0ad": "com.play0ad.zeroad", "onlyoffice-bin": "org.onlyoffice.desktopeditors", "gnome-boxes": "org.gnome.Boxes",
    "jdownloader2": "org.jdownloader.JDownloader", "pycharm-community-edition": "com.jetbrains.PyCharm-Community",
    "teamspeak3": "com.teamspeak.TeamSpeak3", "discord": "com.discordapp.Discord", "hypnotix": "org.x.Hypnotix",
    "ungoogled-chromium-bin": "io.github.ungoogled_software.ungoogled_chromium", "veracrypt": "org.veracrypt.VeraCrypt",
    "freedownloadmanager": "org.freedownloadmanager.Manager", "jetbrains-toolbox": "com.jetbrains.Toolbox",
    "microsoft-edge-stable-bin": "com.microsoft.Edge", "epic-games-launcher-bin": "com.heroicgameslauncher.hgl",
}

def flathub_by_name(pkg):
    if pkg in FLATHUB_IDS:
        return FLATHUB_IDS[pkg]
    name = pkg.removesuffix("-bin").removesuffix("-git").removesuffix("-desktop")
    hits = (http_json("https://flathub.org/api/v2/search", {"query": name}) or {}).get("hits", [])
    for h in hits[:5]:
        app = h.get("app_id", "")
        if app.lower().endswith("." + name.lower()) or app.lower().split(".")[-1] == name.lower().replace("-", ""):
            return app
    return None

FEX = ("An x86 binary: it may run through FEX-Emu (in [omarchy]), which runs x86 Linux programs on ARM, "
       "but nothing here sets that up, and apps with their own sandbox or DRM often fail.")
UNBUILT = "Arch Linux ARM doesn't build it; it's open source, so it may build on ARM from its Arch package (not done here)."

def status(packages=(), flatpak=None, manual=None):
    """One line: where this comes from on Arch Linux ARM, or why it doesn't."""
    if manual:
        return manual
    notes, ok = [], True
    if packages:
        missing = [p for p in packages if not repo(p)]
        if not missing:
            repos = sorted({repo(p) for p in packages})
            return "✅ repos: " + ", ".join(f"[{r}]" for r in repos)
        aur(missing)
        arm_aur = [p for p in missing if aur_cache.get(p) and ("aarch64" in (aur_cache[p].get("Arch") or []) or "any" in (aur_cache[p].get("Arch") or []))]
        x86_aur = [p for p in missing if aur_cache.get(p) and p not in arm_aur]
        gone = [p for p in missing if not aur_cache.get(p)]
        if len(arm_aur) == len(missing):
            return "🟡 AUR, declared for aarch64: " + ", ".join(arm_aur) + " (built on this machine, not checked by Arch)"
        flat = flatpak or flathub_by_name(packages[0])
        if flat and "aarch64" in flathub(flat):
            return f"✅ Flathub ARM build: {flat}" + (" (the repos don't have it for aarch64)" if packages else "")
        if x86_aur:
            notes.append("AUR, declared for x86 only: " + ", ".join(x86_aur))
        if gone:
            notes.append("not in Arch Linux ARM's repos: " + ", ".join(gone))
        if flat and flathub(flat):
            notes.append(f"Flathub {flat}: x86 only")
        binary = any(p.endswith("-bin") for p in packages) or bool(flat and flathub(flat))
        return "❌ " + "; ".join(notes) + ". " + (FEX if binary else UNBUILT)
    if flatpak:
        arches = flathub(flatpak)
        if "aarch64" in arches:
            return f"✅ Flathub ARM build: {flatpak}"
        return f"❌ Flathub {flatpak}: x86 only. " + FEX
    return "—"

# ── The items, from each project's sources ─────────────────────────────────────────────────────────────────────
# (name, what it does, packages, flatpak id or None, manual status or None)

OMARCHY = [  # basecamp/omarchy bin/omarchy-install-*, with each script's own summary
 ("ai-chatgpt", "ChatGPT / Codex desktop app", ["openai-codex-desktop"], None, None),
 ("ai-claude", "Claude desktop app", ["claude-desktop"], None, None),
 ("ai-cli claude", "Claude Code", ["claude-code"], None, None),
 ("ai-cli codex", "OpenAI Codex CLI", ["openai-codex"], None, None),
 ("ai-cli grok", "Grok CLI", ["grok-cli"], None, None),
 ("ai-cli opencode", "opencode", ["opencode"], None, None),
 ("ai-cli copilot", "GitHub Copilot CLI", ["github-copilot-cli"], None, None),
 ("ai-cli crush", "Crush", ["crush-bin"], None, None),
 ("ai-cli cursor-agent", "Cursor agent CLI", ["cursor-cli"], None, None),
 ("ai-cli agy", "Antigravity CLI", ["antigravity-cli"], None, None),
 ("ai-cli qwen", "Qwen Code", ["qwen-code"], None, None),
 ("ai-cli kimi", "Kimi Code", ["kimi-code"], None, None),
 ("ai-cli amp", "Amp CLI", ["amp-cli"], None, None),
 ("ai-cli kilo", "Kilo Code CLI", ["kilocode-cli"], None, None),
 ("ai-cli devin", "Devin CLI", ["devin-cli"], None, None),
 ("ai-herdr", "Herdr desktop app (vendor installer)", [], None, "🟡 vendor installer script; check the vendor for ARM builds"),
 ("ai-hermes / hermes-cli", "Hermes desktop agent", ["hermes-desktop"], None, None),
 ("ai-openclaw / openclaw-cli", "OpenClaw agent platform", ["openclaw"], None, None),
 ("ai-t3-code / t3code-app", "T3 Code", ["t3code-bin"], None, None),
 ("browser chromium", "Chromium (Omarchy's build: Snapdragon video decode)", ["chromium"], None, None),
 ("browser firefox", "Firefox", ["firefox"], None, None),
 ("browser google-chrome", "Google Chrome", ["google-chrome"], None, None),
 ("browser edge", "Microsoft Edge", ["microsoft-edge-stable-bin"], None, None),
 ("browser brave", "Brave", ["brave-bin"], None, None),
 ("browser zen", "Zen Browser", ["zen-browser-bin"], None, None),
 ("browser ladybird", "Ladybird", ["ladybird-bin"], None, None),
 ("browser-extensions", "Omarchy's bundled Chromium extensions", [], None, "✅ files only (Omarchy-specific)"),
 ("camera", "Let Chromium use Snapdragon cameras", [], None, "✅ Snapdragon: Chromium flags (arch-minimal candidate)"),
 ("video-decode", "Let Chromium decode video on the Snapdragon video chip", [], None, "✅ Snapdragon: Chromium flags (arch-minimal candidate)"),
 ("chromium-claude", "Claude extension for Chromium", [], None, "✅ browser extension"),
 ("chromium-ytdlp", "yt-dlp native messaging host for Chromium", ["yt-dlp"], None, None),
 ("cli-basecamp", "Basecamp CLI", ["basecamp-cli"], None, None),
 ("cli-hey", "HEY CLI", ["hey-cli"], None, None),
 ("dev-env", "Ruby, Node, Bun, Deno, Go, PHP, Python, Elixir, Rust, Java, Zig, OCaml, .NET, Clojure, Scala via mise", ["mise"], None, None),
 ("dictation-hex", "Hex dictation", ["hex-bin"], None, None),
 ("dictation-superwhisper", "Superwhisper dictation", ["superwhisper-bin"], None, None),
 ("dictation-voxtype", "Voxtype dictation", ["voxtype-bin", "wtype"], None, None),
 ("docker-dbs", "Databases (MySQL, Postgres, Redis, MongoDB...) in Docker containers", ["docker"], None, None),
 ("editor-emacs", "Emacs", ["emacs"], None, None),
 ("editor-helix", "Helix", ["helix"], None, None),
 ("editor-vscode", "VS Code", ["visual-studio-code-bin"], None, None),
 ("editor-zed", "Zed", ["zed"], None, None),
 ("flatpak", "Flatpak and Flathub", ["flatpak"], None, None),
 ("font", "Nerd Fonts", ["ttf-jetbrains-mono-nerd"], None, None),
 ("gaming-battlenet", "Battle.net via umu-launcher + GE-Proton", ["umu-launcher"], None, None),
 ("gaming-epic", "Epic Games Launcher", ["epic-games-launcher-bin"], None, None),
 ("gaming-geforce-now", "GeForce NOW", [], "com.nvidia.geforcenow", None),
 ("gaming-gpu-lib32", "32-bit graphics drivers", [], None, "➖ not applicable: ARM has no 32-bit x86 libraries"),
 ("gaming-heroic", "Heroic Games Launcher", ["heroic-games-launcher-bin"], "com.heroicgameslauncher.hgl", None),
 ("gaming-lutris", "Lutris with Wine and DXVK", ["lutris", "umu-launcher"], None, None),
 ("gaming-retroarch", "RetroArch with libretro cores", ["retroarch", "retroarch-assets-xmb", "libretro-core-info"], None, None),
 ("gaming-steam", "Steam", ["steam"], None, None),
 ("gaming-tools", "MangoHud, Gamescope, GameMode", ["mangohud", "gamescope", "gamemode"], None, None),
 ("gaming-xbox-cloud", "Xbox Cloud Gaming (web app)", [], None, "✅ web app in the browser"),
 ("gaming-xbox-controllers", "xpadneo Xbox controller driver", ["xpadneo-dkms"], None, None),
 ("service-1password", "1Password", ["1password", "1password-cli"], None, None),
 ("service-dropbox", "Dropbox", ["dropbox", "dropbox-cli"], None, None),
 ("service-microsoft", "Outlook, Word, Excel, PowerPoint, Teams, OneDrive (web apps)", [], None, "✅ web apps in the browser"),
 ("service-nordvpn", "NordVPN", ["nordvpn-bin"], None, None),
 ("service-once", "ONCE", ["once-bin"], None, None),
 ("service-signal", "Signal", ["signal-desktop"], None, None),
 ("service-sunshine", "Sunshine game streaming", ["sunshine"], None, None),
 ("service-tailscale", "Tailscale", ["tailscale"], None, None),
 ("terminal", "Alacritty, Ghostty, Kitty, foot...", ["alacritty", "ghostty", "kitty"], None, None),
 ("preinstalls", "Omarchy's default apps (web apps, TUIs, packages)", [], None, "➖ Omarchy-specific"),
]

CACHY_HELLO = [  # CachyOS/CachyOS-Welcome: tweaks, fixes and installs
 ("tweak: profile-sync-daemon", "Browser profiles in RAM", ["profile-sync-daemon"], None, None),
 ("tweak: systemd-oomd", "Kill the largest process before memory runs out", ["systemd"], None, None),
 ("tweak: bpftune", "Automatic network tuning", ["bpftune-git"], None, None),
 ("tweak: bluetooth", "Bluetooth service", ["bluez"], None, None),
 ("tweak: ananicy-cpp", "Automatic process priorities", ["ananicy-cpp"], None, None),
 ("tweak: cachy-update", "Update notifier in the tray", ["cachy-update"], None, "➖ CachyOS-specific (arch-apps could offer its own)"),
 ("fix: remove db lock", "Remove pacman's lock", [], None, "✅ commands only"),
 ("fix: reinstall all packages", "Reinstall every package", [], None, "✅ commands only"),
 ("fix: reset keyrings", "Rebuild pacman's keyring", [], None, "✅ commands only"),
 ("fix: system update", "pacman -Syu", [], None, "✅ commands only"),
 ("fix: remove orphans", "Remove unneeded packages", [], None, "✅ commands only"),
 ("fix: clear package cache", "paccache", ["pacman-contrib"], None, None),
 ("fix: rank mirrors", "Fastest mirrors", ["rate-mirrors"], None, None),
 ("DNS server", "Change DNS, encrypted DNS via blocky", ["blocky"], None, None),
 ("install: gaming packages", "cachyos-gaming-meta (Steam, Wine, Proton, Lutris...)", ["cachyos-gaming-meta"], None, "➖ CachyOS meta package; see the Gaming items"),
 ("install: Winboat", "Windows apps through a Windows VM", ["winboat-bin"], None, None),
 ("install: VRAM management", "Foreground-first VRAM", [], None, "➖ dmemcg tuning for desktop GPUs"),
 ("install: Easy Anti-Cheat setup", "Secure Boot + EAC kernel", [], None, "➖ x86 gaming kernel"),
 ("kernel manager", "Switch kernels", [], None, "➖ arch-minimal uses linux-omarchy, the kernel with Snapdragon support"),
 ("scx-manager", "sched-ext schedulers", ["scx-scheds"], None, None),
 ("btrfs-assistant / snapper", "Snapshots", ["btrfs-assistant", "snapper"], None, None),
]

BAZZITE = [  # ublue-os/bazzite system_files/**/just/*.just: ujust recipes
 ("setup-sunshine", "Sunshine streaming host", ["sunshine"], "dev.lizardbyte.app.Sunshine", None),
 ("setup-sunshine virtual-monitor", "Virtual monitor while streaming (Plasma)", ["krfb", "jq"], None, None),
 ("install-punktfunk", "Punktfunk streaming host", [], None, "🟡 vendor installer; Fedora system extension"),
 ("tailscale", "Tailscale", ["tailscale"], None, None),
 ("cockpit", "Web-based system admin", ["cockpit"], None, None),
 ("setup-virtualization", "KVM, virt-manager, VFIO", ["virt-manager", "qemu-full"], None, None),
 ("configure-waydroid", "Android apps (Waydroid)", ["waydroid"], None, None),
 ("setup-decky", "Decky Loader for Steam Game Mode", [], None, "➖ Steam Deck / Game Mode"),
 ("get-emudeck", "EmuDeck", [], None, "🟡 vendor installer; x86 AppImage"),
 ("get-lsfg", "Lossless Scaling frame generation", ["lsfg-vk"], None, None),
 ("get-protonplus", "ProtonPlus (Proton versions)", [], "com.vysp3r.ProtonPlus", None),
 ("get-steamcmd", "SteamCMD", ["steamcmd"], None, None),
 ("openrgb", "OpenRGB", ["openrgb"], None, None),
 ("install-coolercontrol", "CoolerControl", ["coolercontrol"], None, None),
 ("install-openrazer", "OpenRazer", ["openrazer-daemon"], None, None),
 ("opentabletdriver", "OpenTabletDriver", ["opentabletdriver"], None, None),
 ("install-displaylink", "DisplayLink docks", ["evdi"], None, None),
 ("install-jetbrains-toolbox", "JetBrains Toolbox", ["jetbrains-toolbox"], None, None),
 ("resilio-sync", "Resilio Sync", ["rslsync"], None, None),
 ("install-boxtron", "Boxtron (DOS games in Steam)", ["dosbox-staging"], None, None),
 ("install-amethyst-mod-manager", "Amethyst mod manager", [], None, "🟡 vendor download"),
 ("asus", "asusctl (ASUS keyboard lights, fans, profiles)", ["asusctl"], None, "🟡 in the repos, but made for ASUS x86 laptops' firmware interfaces"),
 ("setup-virtual-surround / channels", "PipeWire virtual surround", ["pipewire"], None, None),
 ("restart-pipewire", "Restart sound", [], None, "✅ commands only"),
 ("wol", "Wake-on-LAN", ["ethtool"], None, None),
 ("ssh", "Turn the SSH server on or off", ["openssh"], None, None),
 ("configure-snapshots", "Snapshots", ["snapper"], None, None),
 ("automounting", "Automount drives", ["udisks2"], None, None),
 ("update", "Update everything", [], None, "✅ commands only"),
 ("get-media-app / apps", "Media apps (Jellyfin...)", [], "com.github.iwalton3.jellyfin-media-player", None),
 ("88-bazzite-webapps", "Web apps", [], None, "✅ web apps in the browser"),
 ("fix-proton-hang / fix-reset-steam", "Steam fixes", [], None, "✅ commands only (when Steam runs)"),
 ("toggle-i915-sleep-fix, gigabyte-wake-fix, intel ethernet, amd-hdmi21, global-fsr4/dlss, ryzenadj", "x86 hardware fixes", [], None, "➖ x86 hardware (Intel, AMD, NVIDIA, Gigabyte)"),
 ("Steam Deck / Game Mode recipes", "Deck BIOS, game mode session, SD cards, controller firmware...", [], None, "➖ Steam Deck and SteamOS-style session"),
 ("verify-image, rebase, grub, bazzite-cli, changelogs", "Image and boot management", [], None, "➖ Fedora Atomic (rpm-ostree) and GRUB"),
]

def table(title, rows, intro):
    out = [f"## {title}", "", intro, "", "| Item | What it is | On Arch Linux ARM |", "|---|---|---|"]
    for name, what, pkgs, flat, manual in rows:
        s = status(pkgs, flat, manual)
        out.append(f"| `{name}` | {what} | {s} |")
        print(f"{title[:8]:8} {name[:40]:40} {s[:90]}", file=sys.stderr, flush=True)
    return "\n".join(out) + "\n"

def cachy_pkglist(path):
    cats, cur = [], None
    for line in open(path):
        if line.startswith("- name:"):
            cur = (line.split(":", 1)[1].strip().strip('"'), []); cats.append(cur)
        elif line.startswith("    - ") and cur:
            cur[1].append(line[6:].split("#")[0].strip())
    rows = []
    for cat, entries in cats:
        for e in entries:
            pk = e.split()
            rows.append((pk[0], cat, pk, None, None))
    return rows

parts = ["# What CachyOS, Omarchy and Bazzite install, and what of it runs on Arch Linux ARM", "",
         "Generated by `tools/inventory.py` against Arch Linux ARM and Omarchy's aarch64 repos, the AUR and Flathub.",
         "✅ runs on ARM from a source arch-apps uses. 🟡 possible, with a catch (the note says which). "
         "❌ x86 only. ➖ doesn't apply to Arch Linux ARM on a laptop.", "",
         "**x86 apps on ARM.** Omarchy's ARM repo has FEX-Emu and box64, which run x86 Linux programs on ARM, "
         "and Steam's ARM client uses FEX for games. For other x86-only apps they're a do-it-yourself route, "
         "and none of the items below rely on them.", ""]
parts.append(table("Omarchy", OMARCHY, "Omarchy's `omarchy-install-*` commands (its Install menu)."))
parts.append(table("CachyOS Hello", CACHY_HELLO, "CachyOS Hello's tweaks, fixes and installs."))
if PKGLIST:
    parts.append(table("CachyOS package installer", cachy_pkglist(PKGLIST), "Every app in CachyOS's package installer (`pkglist.yaml`), by category."))
parts.append(table("Bazzite", BAZZITE, "Bazzite's `ujust` recipes that install or set something up."))
print("\n".join(parts))
