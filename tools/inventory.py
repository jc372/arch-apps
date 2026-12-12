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
            if aur_cache[p]:
                aur_cache[p]["Arch"] = srcinfo_arches(aur_cache[p].get("PackageBase") or p)

def srcinfo_arches(base):
    """The architectures a PKGBUILD declares, from the AUR's .SRCINFO (the RPC doesn't return them)."""
    try:
        url = "https://aur.archlinux.org/cgit/aur.git/plain/.SRCINFO?h=" + urllib.parse.quote(base)
        req = urllib.request.Request(url, headers={"User-Agent": "arch-apps-inventory"})
        with urllib.request.urlopen(req, timeout=20) as r:
            text = r.read().decode(errors="replace")
    except Exception:
        return []
    return sorted({line.split("=", 1)[1].strip() for line in text.splitlines() if line.strip().startswith("arch =")})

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
    "microsoft-edge-stable-bin": "com.microsoft.Edge",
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

def description(pkgs, flat):
    """A one-line description from the repos, the AUR or Flathub, for entries listed by package name only."""
    for p in pkgs[:1]:
        out = subprocess.run(["pacman", "--config", CONF, "--dbpath", DB, "-Si", p], capture_output=True, text=True).stdout
        for line in out.splitlines():
            if line.startswith("Description"):
                return line.split(":", 1)[1].strip()
        aur([p])
        if aur_cache.get(p):
            return aur_cache[p].get("Description") or ""
    if flat:
        d = http_json(f"https://flathub.org/api/v2/appstream/{flat}") or {}
        return d.get("summary") or ""
    return ""

# ── x86-only apps: will they run through FEX-Emu? ──────────────────────────────────────────────────────────────
# A judgment from how each app is built, not a test: FEX-Emu translates ordinary x86 Linux programs well (Electron
# and Qt apps, .NET and Java games), and poorly or not at all for programs that bring their own JIT or kernel
# driver, or anti-cheat. Keyed by package name or Flathub id. (verdict, reason, native alternative)
OUTLOOK = {
    "discord": ("likely", "an Electron app", "Vesktop (Flathub ARM build), or discord.com in the browser"),
    "com.discordapp.Discord": ("likely", "an Electron app", "Vesktop (Flathub ARM build), or discord.com in the browser"),
    "spotify-launcher": ("likely", "the launcher is in the repos, but the Spotify it downloads is x86 (CEF)", "open.spotify.com in the browser"),
    "com.spotify.Client": ("likely", "a CEF (Chromium) app", "open.spotify.com in the browser"),
    "com.slack.Slack": ("likely", "an Electron app", "Slack in the browser"),
    "us.zoom.Zoom": ("likely", "a Qt app; camera and screen sharing are the weak spots", "Zoom in the browser"),
    "teamspeak3": ("likely", "a Qt app", None),
    "com.teamspeak.TeamSpeak": ("likely", "an Electron app", None),
    "microsoft-edge-stable-bin": ("likely", "a Chromium build", "Chromium (native)"),
    "com.microsoft.Edge": ("likely", "a Chromium build", "Chromium (native)"),
    "google-chrome": ("likely", "Chrome; Google publishes no Linux ARM build", "Chromium (native)"),
    "sh.ppy.osu": ("likely", "a .NET game; FEX runs .NET well, but rhythm timing suffers from any stutter", None),
    "at.vintagestory.VintageStory": ("likely", "a .NET game", None),
    "com.mojang.Minecraft": ("likely", "the official launcher is x86", "Prism Launcher (native): Minecraft Java runs natively on ARM"),
    "io.itch.itch": ("likely", "an Electron app; most itch.io games are x86 too, each its own FEX case", None),
    "io.github.sharkwouter.Minigalaxy": ("likely", "Python and GTK; GOG's Linux games are x86, each its own FEX case", "Heroic (Flathub ARM build)"),
    "com.parsecgaming.parsec": ("unlikely", "low-latency video decode through translation", "Moonlight (native) with Sunshine"),
    "com.valvesoftware.SteamLink": ("likely", "Qt app; decode through translation", "Moonlight (native) with Sunshine"),
    "tv.plex.PlexDesktop": ("likely", "a Qt/CEF app", "Plex in the browser"),
    "com.usebottles.bottles": ("unlikely", "only the x86 app is published, and it manages x86 Wine builds; Windows games themselves run on ARM through an ARM64 (Arm64EC) Proton", "Heroic (ARM build) with an ARM64 Proton, or Steam's ARM64 Proton"),
    "ru.linux_gaming.PortProton": ("unlikely", "same as Bottles: x86 app, x86 Wine builds", "Heroic (ARM build) with an ARM64 Proton"),
    "io.github.Faugus.faugus-launcher": ("unlikely", "only the x86 app is published, with x86 Proton builds", "Heroic (ARM build) with an ARM64 Proton, or Steam's ARM64 Proton"),
    "net.pcsx2.PCSX2": ("unlikely", "an emulator with its own x86 JIT: translating that is too slow", None),
    "info.cemu.Cemu": ("unlikely", "an emulator with its own x86 JIT", None),
    "net.shadps4.shadPS4": ("unlikely", "runs PS4 x86 code directly: needs an x86 CPU", None),
    "org.vinegarhq.Sober": ("unlikely", "Roblox's Android x86 build, with anti-cheat", None),
    "com.unity.UnityHub": ("unlikely", "the editor is heavy and x86-only", "Godot (native)"),
    "virtualbox": ("unlikely", "needs its own x86 kernel driver", "virt-manager (native, KVM)"),
    "freedownloadmanager": ("likely", "a Qt app", None),
    "xdm-app": ("likely", ".NET app", None),
    "veracrypt": ("unbuilt", None, None),
    "blender": ("unbuilt", None, None),
    "handbrake": ("unbuilt", None, None),
    "firefox-esr-bin": ("vendor", "Mozilla publishes Firefox ESR for Linux ARM64 (download.mozilla.org, os=linux64-aarch64)", None),
    "jetbrains-toolbox": ("vendor", "JetBrains publishes the Toolbox for Linux ARM64 (its linuxARM64 download)", None),
    "nordvpn-bin": ("likely", "a Go command-line client; its kernel side is WireGuard, which ARM has", None),
    "epic-games-launcher-bin": ("unlikely", "the Windows launcher in Wine", "Heroic (Flathub ARM build)"),
    "com.nvidia.geforcenow": ("likely", "streams in a Chromium shell", "play.geforcenow.com in Chromium"),
    "resilio-sync": ("likely", "a plain x86 daemon", "Syncthing (native)"),
    "rslsync": ("likely", "a plain x86 daemon", "Syncthing (native)"),
    "steamcmd": ("likely", "Steam's x86 command-line client; Steam on ARM already runs through FEX", None),
}

TRAPS = {"spotify-launcher"}

# x86 apps with a script in x86/ that installs them for one user and starts them through FEX-Emu. Linked from their
# rows, to read before running.
SCRIPTS = {"discord": "discord.sh", "com.spotify.Client": "spotify.sh", "spotify-launcher": "spotify.sh",
           "com.slack.Slack": "slack.sh", "us.zoom.Zoom": "zoom.sh", "google-chrome": "google-chrome.sh",
           "microsoft-edge-stable-bin": "microsoft-edge.sh", "com.mojang.Minecraft": "minecraft-launcher.sh",
           "sh.ppy.osu": "osu.sh", "steamcmd": "steamcmd.sh",
           "teamspeak3": "teamspeak.sh"}   # in the ARM repos, yet what they run is x86

def status(pkgs, flat, manual, key):
    """(rank, text): where it comes from on Arch Linux ARM, or why not. Rank orders the rows."""
    if manual:
        return ({"✅": 0, "🟡": 1, "🟠": 2, "❌": 3, "➖": 4}.get(manual[0], 1), manual)
    look = OUTLOOK.get(key) or OUTLOOK.get(flat or "") or next((OUTLOOK[p] for p in pkgs if p in OUTLOOK), None)
    if key in TRAPS:
        v, why, alt = look
        return (2, f"🟠 x86 inside: {why}. Likely works through FEX-Emu." + (f" Native: {alt}." if alt else ""))
    if pkgs and all(repo(p) for p in pkgs):
        repos = sorted({repo(p) for p in pkgs})
        note = " (Omarchy's repo: Arch Linux ARM doesn't package it)" if repos == ["omarchy"] else ""
        return (0, "✅ " + ", ".join(f"[{r}]" for r in repos) + note)
    missing = [p for p in pkgs if not repo(p)]
    if missing:
        aur(missing)
    arm_aur = [p for p in missing if aur_cache.get(p) and set(aur_cache[p].get("Arch") or []) & {"aarch64", "any"}]
    # A Flathub ARM build (built and signed by Flathub) before an AUR one (built on the laptop from a recipe).
    flat = flat or (flathub_by_name(pkgs[0]) if pkgs else None)
    if flat and "aarch64" in flathub(flat):
        return (0, f"✅ Flathub ARM build: `{flat}`")
    if missing and len(arm_aur) == len(missing):
        return (1, "🟡 AUR, declared for ARM: " + ", ".join(arm_aur) + " (built on the laptop; not checked by Arch)")
    look = look or OUTLOOK.get(flat or "")
    if look and look[0] == "likely":
        return (2, f"🟠 x86 only ({look[1]}): likely works through FEX-Emu, untested." + (f" Native: {look[2]}." if look[2] else ""))
    if look and look[0] == "vendor":
        return (1, f"🟡 native ARM build from the vendor: {look[1]}. Not in a repo, so it doesn't update with the system.")
    if look and look[0] == "unbuilt":
        return (3, "❌ " + UNBUILT)
    if look and look[0] == "unlikely":
        return (3, f"❌ x86 only: {look[1]}." + (f" Instead: {look[2]}." if look[2] else ""))
    binary = any(p.endswith("-bin") for p in pkgs) or bool(flat and flathub(flat))
    if binary:
        return (3, "❌ x86 only; untested through FEX-Emu.")
    return (3, "❌ Arch Linux ARM doesn't build it. Open source, so it may build on ARM from the Arch package (not done here).")

# ── The items ──────────────────────────────────────────────────────────────────────────────────────────────────
# (type, item as its project calls it, what it is, packages, Flathub id, status written by hand)
G_STORE, G_EMU, G_GAME, G_TOOL = "Gaming › Stores and launchers", "Gaming › Emulators", "Gaming › Games", "Gaming › Tools"
STREAM, BROWSER, CHAT, AI, DEV = "Streaming and remote play", "Browsers", "Communication", "AI and agents", "Development"
OFFICE, AUDIO, VIDEO, GFX = "Office and notes", "Media › Music and audio", "Media › Video", "Graphics and design"
NET, SEC, HW, SYS = "Internet and downloads", "Security and privacy", "Hardware", "System"
VIRT, FIX, SNAP = "Virtualization and x86 apps", "Fixes and maintenance", "Snapdragon"

OMARCHY = [  # basecamp/omarchy bin/omarchy-install-*
 (AI, "ai-chatgpt", "ChatGPT / Codex desktop app", ["openai-codex-desktop"], None, None),
 (AI, "ai-claude", "Claude desktop app", ["claude-desktop"], None, None),
 (AI, "ai-cli claude", "Claude Code", ["claude-code"], None, None),
 (AI, "ai-cli codex", "OpenAI Codex CLI", ["openai-codex"], None, None),
 (AI, "ai-cli grok", "Grok CLI", ["grok-cli"], None, None),
 (AI, "ai-cli opencode", "opencode", ["opencode"], None, None),
 (AI, "ai-cli copilot", "GitHub Copilot CLI", ["github-copilot-cli"], None, None),
 (AI, "ai-cli crush", "Crush", ["crush-bin"], None, None),
 (AI, "ai-cli cursor-agent", "Cursor agent CLI", ["cursor-cli"], None, None),
 (AI, "ai-cli agy", "Antigravity CLI", ["antigravity-cli"], None, None),
 (AI, "ai-cli qwen", "Qwen Code", ["qwen-code"], None, None),
 (AI, "ai-cli kimi", "Kimi Code", ["kimi-code"], None, None),
 (AI, "ai-cli amp", "Amp CLI", ["amp-cli"], None, None),
 (AI, "ai-cli kilo", "Kilo Code CLI", ["kilocode-cli"], None, None),
 (AI, "ai-cli devin", "Devin CLI", ["devin-cli"], None, None),
 (AI, "ai-herdr", "Herdr desktop app", [], None, "🟡 vendor installer script; check the vendor for ARM builds"),
 (AI, "ai-hermes", "Hermes desktop agent", ["hermes-desktop"], None, None),
 (AI, "ai-openclaw", "OpenClaw agent platform", ["openclaw"], None, None),
 (AI, "ai-t3-code", "T3 Code", ["t3code-bin"], None, None),
 (BROWSER, "browser chromium", "Chromium", ["chromium"], None, None),
 (BROWSER, "browser firefox", "Firefox", ["firefox"], None, None),
 (BROWSER, "browser google-chrome", "Google Chrome", ["google-chrome"], None, None),
 (BROWSER, "browser edge", "Microsoft Edge", ["microsoft-edge-stable-bin"], None, None),
 (BROWSER, "browser brave", "Brave", ["brave-bin"], None, None),
 (BROWSER, "browser zen", "Zen Browser", ["zen-browser-bin"], None, None),
 (BROWSER, "browser ladybird", "Ladybird", ["ladybird-bin"], None, None),
 (BROWSER, "chromium-claude", "Claude extension for Chromium", [], None, "✅ a browser extension"),
 (BROWSER, "chromium-ytdlp", "yt-dlp for Chromium (download videos)", ["yt-dlp"], None, None),
 (SNAP, "camera", "Chromium uses the Snapdragon cameras", [], None, "✅ in arch-minimal's install (Chromium settings)"),
 (SNAP, "video-decode", "Chromium decodes video on the Snapdragon video chip", [], None, "✅ in arch-minimal's install (Chromium settings)"),
 (OFFICE, "cli-basecamp", "Basecamp CLI", ["basecamp-cli"], None, None),
 (OFFICE, "cli-hey", "HEY CLI", ["hey-cli"], None, None),
 (DEV, "dev-env", "Languages through mise: Ruby, Node, Bun, Deno, Go, PHP, Python, Elixir, Rust, Java, Zig...", ["mise"], None, None),
 (AUDIO, "dictation-hex", "Hex dictation", ["hex-bin"], None, None),
 (AUDIO, "dictation-superwhisper", "Superwhisper dictation", ["superwhisper-bin"], None, None),
 (AUDIO, "dictation-voxtype", "Voxtype dictation", ["voxtype-bin", "wtype"], None, None),
 (DEV, "docker-dbs", "Databases (MySQL, Postgres, Redis...) in Docker", ["docker"], None, None),
 (DEV, "editor-emacs", "Emacs", ["emacs"], None, None),
 (DEV, "editor-helix", "Helix", ["helix"], None, None),
 (DEV, "editor-vscode", "VS Code", ["visual-studio-code-bin"], None, None),
 (DEV, "editor-zed", "Zed", ["zed"], None, None),
 (SYS, "flatpak", "Flatpak and Flathub", ["flatpak"], None, None),
 (SYS, "font", "Nerd Fonts", ["ttf-jetbrains-mono-nerd"], None, None),
 (G_STORE, "gaming-battlenet", "Battle.net (Wine)", [], None, "🟡 Untested: an ARM64 (Arm64EC) Proton can run x86 Windows programs, so Battle.net may run as a Heroic \"add game\"; games with kernel anti-cheat won't"),
 (G_STORE, "gaming-epic", "Epic Games Launcher (Wine)", ["epic-games-launcher-bin"], None, None),
 (STREAM, "gaming-geforce-now", "GeForce NOW", [], "com.nvidia.geforcenow", None),
 (G_TOOL, "gaming-gpu-lib32", "32-bit graphics drivers", [], None, "➖ ARM has no 32-bit x86 libraries"),
 (G_STORE, "gaming-heroic", "Heroic Games Launcher (Epic, GOG, Amazon)", ["heroic-games-launcher"], "com.heroicgameslauncher.hgl", None),
 (G_STORE, "gaming-lutris", "Lutris", ["lutris"], None, None),
 (G_EMU, "gaming-retroarch", "RetroArch with libretro cores", ["retroarch"], None, None),
 (G_STORE, "gaming-steam", "Steam", ["steam"], None, "✅ [omarchy]: Steam's ARM client, which runs x86 games through FEX-Emu"),
 (G_TOOL, "gaming-tools", "MangoHud, Gamescope, GameMode", ["mangohud", "gamescope", "gamemode"], None, None),
 (STREAM, "gaming-xbox-cloud", "Xbox Cloud Gaming", [], None, "✅ in the browser"),
 (G_TOOL, "gaming-xbox-controllers", "Xbox wireless controllers (xpadneo)", ["xpadneo-dkms"], None, None),
 (SEC, "service-1password", "1Password", ["1password"], None, None),
 (NET, "service-dropbox", "Dropbox", ["dropbox"], None, None),
 (OFFICE, "service-microsoft", "Outlook, Word, Excel, PowerPoint, Teams, OneDrive", [], None, "✅ web apps in the browser"),
 (SEC, "service-nordvpn", "NordVPN", ["nordvpn-bin"], None, None),
 (DEV, "service-once", "ONCE (37signals' self-hosted apps)", ["once-bin"], None, None),
 (CHAT, "service-signal", "Signal", ["signal-desktop"], None, None),
 (STREAM, "service-sunshine", "Sunshine (stream this laptop's games and screen)", ["sunshine"], None, None),
 (NET, "service-tailscale", "Tailscale", ["tailscale"], None, None),
 (SYS, "terminal", "Terminals: Alacritty, Ghostty, Kitty", ["alacritty", "ghostty", "kitty"], None, None),
]

CACHY_HELLO = [  # CachyOS/CachyOS-Welcome
 (SYS, "tweak: profile-sync-daemon", "Browser profiles in RAM", ["profile-sync-daemon"], None, None),
 (SYS, "tweak: systemd-oomd", "Stop the biggest program before memory runs out", [], None, "✅ part of systemd"),
 (NET, "tweak: bpftune", "Automatic network tuning", ["bpftune-git"], None, None),
 (SYS, "tweak: ananicy-cpp", "Automatic process priorities", ["ananicy-cpp"], None, None),
 (SYS, "tweak: cachy-update", "Update notifier in the tray", [], None, "➖ CachyOS's own (Apps & Helpers could offer one)"),
 (FIX, "fix: remove db lock", "Remove pacman's lock", [], None, "✅ commands only"),
 (FIX, "fix: reinstall all packages", "Reinstall every package", [], None, "✅ commands only"),
 (FIX, "fix: reset keyrings", "Rebuild pacman's keyring", [], None, "✅ commands only"),
 (FIX, "fix: system update", "Update everything", [], None, "✅ commands only"),
 (FIX, "fix: remove orphans", "Remove unneeded packages", [], None, "✅ commands only"),
 (FIX, "fix: clear package cache", "Clear old packages (paccache)", ["pacman-contrib"], None, None),
 (FIX, "fix: rank mirrors", "Pick the fastest mirrors", ["rate-mirrors"], None, None),
 (NET, "DNS server", "Change DNS; encrypted DNS through blocky", ["blocky"], None, None),
 (G_STORE, "install: gaming packages", "CachyOS's gaming bundle", [], None, "➖ CachyOS meta package; see the Gaming items"),
 (VIRT, "install: Winboat", "Windows apps through a Windows VM", ["winboat-bin"], None, "❌ runs x86 Windows in a VM: needs an x86 CPU (Windows on ARM in a VM is a separate project)"),
 (G_TOOL, "install: VRAM management", "Foreground-first VRAM", [], None, "➖ desktop GPUs"),
 (G_TOOL, "install: Easy Anti-Cheat setup", "Secure Boot + anti-cheat kernel", [], None, "➖ x86 gaming kernel"),
 (SYS, "kernel manager", "Switch kernels", [], None, "➖ arch-minimal uses linux-omarchy, the kernel with Snapdragon support"),
]

BAZZITE = [  # ublue-os/bazzite ujust recipes
 (STREAM, "setup-sunshine", "Sunshine", ["sunshine"], None, None),
 (STREAM, "setup-sunshine virtual-monitor", "Virtual screen while streaming (Plasma)", ["krfb", "jq"], None, None),
 (STREAM, "install-punktfunk", "Punktfunk streaming host", [], None, "🟡 vendor installer, made for Fedora"),
 (NET, "tailscale", "Tailscale", ["tailscale"], None, None),
 (SYS, "cockpit", "Web-based system admin", ["cockpit"], None, None),
 (VIRT, "setup-virtualization", "Virtual machines (KVM, virt-manager)", ["virt-manager"], None, None),
 (VIRT, "configure-waydroid", "Android apps (Waydroid)", ["waydroid"], None, None),
 (G_TOOL, "setup-decky", "Decky Loader", [], None, "➖ Steam Deck Game Mode"),
 (G_EMU, "get-emudeck", "EmuDeck", [], None, "🟡 vendor script, x86 AppImage; the emulators it installs mostly have ARM builds (see Emulators)"),
 (G_TOOL, "get-lsfg", "Lossless Scaling frame generation", ["lsfg-vk"], None, None),
 (G_TOOL, "get-protonplus", "ProtonPlus (Proton versions)", ["protonplus"], "com.vysp3r.ProtonPlus", None),
 (G_STORE, "get-steamcmd", "SteamCMD", ["steamcmd"], None, None),
 (HW, "openrgb", "OpenRGB", ["openrgb"], None, None),
 (HW, "install-coolercontrol", "CoolerControl", ["coolercontrol"], None, None),
 (HW, "install-openrazer", "OpenRazer", ["openrazer-daemon"], None, None),
 (HW, "opentabletdriver", "OpenTabletDriver", ["opentabletdriver"], None, None),
 (HW, "install-displaylink", "DisplayLink docks", ["evdi"], None, None),
 (DEV, "install-jetbrains-toolbox", "JetBrains Toolbox", ["jetbrains-toolbox"], None, None),
 (NET, "resilio-sync", "Resilio Sync", ["rslsync"], None, None),
 (G_EMU, "install-boxtron", "DOS games in Steam (DOSBox)", ["dosbox-staging"], None, None),
 (HW, "asus", "asusctl (ASUS lights, fans, profiles)", ["asusctl"], None, "🟡 in the repos, but made for ASUS x86 laptops' firmware"),
 (AUDIO, "setup-virtual-surround", "Virtual surround sound", ["pipewire"], None, None),
 (FIX, "restart-pipewire", "Restart sound", [], None, "✅ commands only"),
 (NET, "wol", "Wake-on-LAN", ["ethtool"], None, None),
 (SYS, "ssh", "SSH server on or off", ["openssh"], None, None),
 (SYS, "configure-snapshots", "Snapshots", ["snapper"], None, None),
 (SYS, "automounting", "Mount drives automatically", ["udisks2"], None, None),
 (FIX, "update", "Update everything", [], None, "✅ commands only"),
 (VIDEO, "media apps", "Jellyfin Media Player", ["jellyfin-media-player"], "com.github.iwalton3.jellyfin-media-player", None),
 (G_TOOL, "Steam fixes", "Fix a Proton hang, reset Steam", [], None, "✅ commands only"),
 (HW, "x86 hardware fixes", "Intel, AMD, NVIDIA and Gigabyte fixes", [], None, "➖ x86 hardware"),
 (G_TOOL, "Steam Deck recipes", "Deck BIOS, Game Mode session, controller firmware", [], None, "➖ Steam Deck"),
 (SYS, "image management", "rebase, rollback, GRUB", [], None, "➖ Fedora Atomic"),
]

EXTRAS = [  # widely used on Linux, in none of the three: chosen here
 (G_STORE, "Prism Launcher", "Minecraft Java: instances, mods, modpacks", ["prismlauncher"], "org.prismlauncher.PrismLauncher", None),
 (G_STORE, "ATLauncher", "Minecraft modpacks", [], "com.atlauncher.ATLauncher", None),
 (G_STORE, "Minecraft (official launcher)", "Mojang's launcher", [], "com.mojang.Minecraft", None),
 (G_STORE, "Minecraft Bedrock Launcher", "Minecraft Bedrock (needs the Android version bought)", [], "io.mrarm.mcpelauncher", None),
 (G_STORE, "Bottles", "Windows apps and games in Wine", [], "com.usebottles.bottles", None),
 (G_STORE, "PortProton", "Windows games in Wine/Proton", [], "ru.linux_gaming.PortProton", None),
 (G_STORE, "Faugus Launcher", "Windows games through umu/Proton", [], "io.github.Faugus.faugus-launcher", None),
 (G_STORE, "Cartridges", "One modern library for Steam, Heroic, Lutris, Bottles, itch and more; launches each game through its own launcher", [], "page.kramo.Cartridges", None),
 (G_STORE, "umu-launcher", "Run Windows games with Proton outside Steam", ["umu-launcher"], None, None),
 (G_STORE, "Minigalaxy", "GOG games", [], "io.github.sharkwouter.Minigalaxy", None),
 (G_STORE, "itch.io", "itch.io games", [], "io.itch.itch", None),
 (G_STORE, "Roblox (Sober)", "Roblox", [], "org.vinegarhq.Sober", None),
 (G_EMU, "Dolphin", "GameCube and Wii", ["dolphin-emu"], "org.DolphinEmu.dolphin-emu", None),
 (G_EMU, "PPSSPP", "PSP", ["ppsspp"], None, None),
 (G_EMU, "DuckStation", "PlayStation", [], "org.duckstation.DuckStation", None),
 (G_EMU, "PCSX2", "PlayStation 2", [], "net.pcsx2.PCSX2", None),
 (G_EMU, "RPCS3", "PlayStation 3", [], "net.rpcs3.RPCS3", None),
 (G_EMU, "shadPS4", "PlayStation 4", [], "net.shadps4.shadPS4", None),
 (G_EMU, "Ryujinx (Ryubing)", "Nintendo Switch", [], "io.github.ryubing.Ryujinx", None),
 (G_EMU, "Cemu", "Wii U", [], "info.cemu.Cemu", None),
 (G_EMU, "Azahar", "Nintendo 3DS", [], "org.azahar_emu.Azahar", None),
 (G_EMU, "melonDS", "Nintendo DS", [], "net.kuribo64.melonDS", None),
 (G_EMU, "mGBA", "Game Boy Advance", [], "io.mgba.mGBA", None),
 (G_EMU, "xemu", "Original Xbox", [], "app.xemu.xemu", None),
 (G_EMU, "Flycast", "Dreamcast", [], "org.flycast.Flycast", None),
 (G_EMU, "ScummVM", "Classic adventure games", ["scummvm"], None, None),
 (G_EMU, "GZDoom", "Doom engine", [], "org.zdoom.GZDoom", None),
 (G_GAME, "Luanti (Minetest)", "Voxel sandbox, like Minecraft", ["luanti"], None, None),
 (G_GAME, "OpenTTD", "Transport Tycoon", ["openttd"], None, None),
 (G_GAME, "OpenRCT2", "RollerCoaster Tycoon 2 (needs the original files)", [], "io.openrct2.OpenRCT2", None),
 (G_GAME, "Space Cadet Pinball", "Windows' 3D Pinball", [], "com.github.k4zmu2a.spacecadetpinball", None),
 (G_GAME, "osu!", "Rhythm game", [], "sh.ppy.osu", None),
 (G_GAME, "Vintage Story", "Survival sandbox", [], "at.vintagestory.VintageStory", None),
 (G_TOOL, "Ludusavi", "Back up game saves", [], "com.github.mtkennerly.ludusavi", None),
 (G_TOOL, "protontricks", "Winetricks for Proton games", [], "com.github.Matoking.protontricks", None),
 (G_TOOL, "AntiMicroX", "Controller to keyboard/mouse mapping", ["antimicrox"], None, None),
 (G_TOOL, "SC Controller", "Steam Controller and gamepad mapping", ["sc-controller"], None, None),
 (STREAM, "Moonlight", "Play games streamed from another PC", ["moonlight-qt"], None, None),
 (STREAM, "Steam Link", "Stream from Steam on another PC", [], "com.valvesoftware.SteamLink", None),
 (STREAM, "Parsec", "Remote desktop and game streaming", [], "com.parsecgaming.parsec", None),
 (CHAT, "Discord", "Discord", [], "com.discordapp.Discord", None),
 (CHAT, "Vesktop", "Discord, in an open client with an ARM build", [], "dev.vencord.Vesktop", None),
 (CHAT, "Slack", "Slack", [], "com.slack.Slack", None),
 (CHAT, "Zoom", "Zoom meetings", [], "us.zoom.Zoom", None),
 (CHAT, "Teams for Linux", "Microsoft Teams (unofficial client)", [], "com.github.IsmaelMartinez.teams_for_linux", None),
 (CHAT, "WhatsApp (ZapZap)", "WhatsApp", [], "com.rtosta.zapzap", None),
 (AUDIO, "Spotify", "Spotify", [], "com.spotify.Client", None),
 (VIDEO, "Plex", "Plex desktop", [], "tv.plex.PlexDesktop", None),
 (VIDEO, "Stremio", "Streaming media center", [], "com.stremio.Stremio", None),
 (VIDEO, "Kdenlive", "Video editor", ["kdenlive"], None, None),
 (SEC, "Bitwarden", "Password manager", ["bitwarden"], "com.bitwarden.desktop", None),
 (SEC, "Proton VPN", "VPN", [], "com.protonvpn.www", None),
 (OFFICE, "Notesnook", "Encrypted notes", [], "com.notesnook.Notesnook", None),
 (OFFICE, "draw.io", "Diagrams", [], "com.jgraph.drawio.desktop", None),
 (DEV, "GitHub Desktop", "Git GUI", [], "io.github.shiftey.Desktop", None),
 (DEV, "Postman", "API testing", [], "com.getpostman.Postman", None),
 (DEV, "IntelliJ IDEA Community", "Java and Kotlin IDE", [], "com.jetbrains.IntelliJ-IDEA-Community", None),
 (DEV, "Godot", "Game engine", ["godot"], "org.godotengine.Godot", None),
 (DEV, "Unity Hub", "Unity game engine", [], "com.unity.UnityHub", None),
 (VIRT, "FEX-Emu", "Runs x86 Linux programs on ARM (Steam on ARM uses it)", ["fex-emu"], None, None),
 (VIRT, "box64", "Another x86-on-ARM translator, often faster for games", ["box64"], None, None),
 (VIRT, "muvm", "A small VM with 4K pages, for x86 apps that need them", ["muvm"], None, None),
 (SYS, "Flatseal", "Flatpak permissions", [], "com.github.tchx84.Flatseal", None),
]

CACHY_TYPES = {"Audio": AUDIO, "Browsers": BROWSER, "Communication": CHAT, "Development": DEV, "Graphics": GFX,
               "Hardware Tools": HW, "Internet": NET, "Mail": CHAT, "Multimedia": VIDEO, "Office": OFFICE,
               "Security": SEC, "System": SYS, "Video": VIDEO, "Virtualization": VIRT}
GAMING = {"steam": G_STORE, "lutris": G_STORE, "heroic-games-launcher": G_STORE, "prismlauncher": G_STORE,
          "retroarch": G_EMU, "dolphin-emu": G_EMU, "mangohud": G_TOOL, "goverlay": G_TOOL, "protonplus": G_TOOL,
          "protonup-qt": G_TOOL, "gamescope": G_TOOL, "moonlight-qt": STREAM, "sunshine": STREAM,
          "cachyos-gaming-applications": G_STORE}

def cachy_pkglist(path):
    rows, cat = [], None
    for line in open(path):
        if line.startswith("- name:"):
            cat = line.split(":", 1)[1].strip().strip('"')
        elif line.startswith("    - ") and cat:
            pk = line[6:].split("#")[0].split()
            kind = GAMING.get(pk[0], G_GAME) if cat == "Games" else CACHY_TYPES.get(cat, SYS)
            if pk[0] in ("cachyos-kernel-manager", "cachyos-benchmarker", "cachyos-gaming-applications"):
                rows.append((kind, pk[0], "", pk, None, "➖ CachyOS's own")); continue
            rows.append((kind, pk[0], "", pk, None, None))
    return rows

ALIASES = {"heroic-games-launcher-bin": "heroic-games-launcher", "moonlight-qt": "moonlight", "rslsync": "resilio-sync",
           "visual-studio-code-bin": "vscode", "code": "code-oss"}

def key_of(pkgs, flat, name):
    if flat in ("com.heroicgameslauncher.hgl",):
        return "heroic-games-launcher"
    by_flat = {v: k for k, v in FLATHUB_IDS.items()}
    k = pkgs[0] if pkgs else by_flat.get(flat) or flat or name
    return ALIASES.get(k, k)

entries = {}
def add(source, rows):
    for kind, item, what, pkgs, flat, manual in rows:
        k = key_of(pkgs, flat, item)
        e = entries.setdefault(k, {"type": kind, "what": what, "pkgs": pkgs, "flat": flat, "manual": manual, "by": [],
                                   "name": None, "desc": ""})
        # The app's name: as "Also popular" names it, else the projects' own label for it, else the package.
        if source == "Also popular":
            e["name"], e["desc"] = item, what
        elif not e["name"] and what:
            e["name"] = what
        e["by"].append(f"{source} `{item}`" if source != "CachyOS installer" else source)
        e["what"] = e["what"] or what
        e["flat"] = e["flat"] or flat
        e["manual"] = e["manual"] or manual
        if e["type"] == SYS and kind != SYS:
            e["type"] = kind

add("Omarchy", OMARCHY)
add("CachyOS Hello", CACHY_HELLO)
if PKGLIST:
    add("CachyOS installer", cachy_pkglist(PKGLIST))
add("Bazzite", BAZZITE)
add("Also popular", EXTRAS)

ORDER = [G_STORE, G_EMU, G_GAME, G_TOOL, STREAM, BROWSER, CHAT, AI, DEV, OFFICE, AUDIO, VIDEO, GFX, NET, SEC, HW,
         SYS, VIRT, SNAP, FIX]
counts = {}
sections = {t: [] for t in ORDER}
for k, e in entries.items():
    if not e["name"]:
        e["name"], e["desc"] = k, description(e["pkgs"], e["flat"])
    rank, text = status(e["pkgs"], e["flat"], e["manual"], k)
    counts[text[0]] = counts.get(text[0], 0) + 1
    sections[e["type"]].append((rank, e["name"].lower(), k, e, text))
    print(f"{e['type'][:20]:20} {k[:30]:30} {text[:80]}", file=sys.stderr, flush=True)

out = ["# Apps and helpers for Arch Linux ARM, by type", "",
       "Everything CachyOS (Hello and its package installer), Omarchy (its install menu) and Bazzite (its `ujust` "
       "recipes) offer to install, plus widely used apps none of them list, checked against Arch Linux ARM and "
       "Omarchy's aarch64 repos, the AUR and Flathub. Generated by `tools/inventory.py`.", "",
       "| | Meaning |", "|---|---|",
       "| ✅ | Runs natively on ARM, from the repos or a Flathub ARM build. |",
       "| 🟡 | Possible, with a catch the note names (AUR build, vendor script). |",
       "| 🟠 | x86 only, but likely works through FEX-Emu: a judgment from how the app is built (Electron, Qt, .NET), not a test. |",
       "| ❌ | x86 only and unlikely to work (its own JIT, kernel driver, anti-cheat), or not built for ARM. |",
       "| ➖ | Doesn't apply to an Arch Linux ARM laptop. |", "",
       "**x86 apps on ARM.** FEX-Emu (in [omarchy]) runs x86 Linux programs on ARM; Steam's ARM client already uses it "
       "for games. Omarchy's `fex-emu` brings its x86 system files (`fex-emu-rootfs-arch`); an x86 program then "
       "starts as `FEX program` (Omarchy's build doesn't start x86 programs on its own). "
       "Native alternatives are named where they exist.", "",
       "**Scripts for x86 apps.** Rows marked *Script* link to a script in `x86/` that installs that app for you "
       "(no root) under `~/.local/share/arch-apps/x86/` and starts it through FEX-Emu. Read it first; "
       "`bash x86/<app>.sh plan` shows what it would run. `x86/lib.sh` holds what they share.", "",
       "Totals: " + ", ".join(f"{s} {counts.get(s, 0)}" for s in "✅🟡🟠❌➖"), ""]
last_top = None
for t in ORDER:
    rows = sorted(sections[t])
    if not rows:
        continue
    top, _, sub = t.partition(" › ")
    if sub:
        if top != last_top:
            out += [f"## {top}", ""]
        out += [f"### {sub}", ""]
    else:
        out += [f"## {t}", ""]
    last_top = top
    out += ["| App | Offered by | On Arch Linux ARM |", "|---|---|---|"]
    for rank, _, k, e, text in rows:
        desc = e["desc"].replace("|", "/")
        label = f"**{e['name']}**" + (f": {desc}" if desc and desc.lower() != e["name"].lower() else "")
        if k in SCRIPTS:
            text += f" **Script: [x86/{SCRIPTS[k]}](../x86/{SCRIPTS[k]})**"
        out.append(f"| {label} | {', '.join(e['by'])} | {text} |")
    out.append("")
print("\n".join(out))
