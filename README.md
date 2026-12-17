# Jigs

Formerly Apps & Helpers (arch-apps); old links redirect here.

Each catalog item is a jig: a short, readable guide that follows another project's installer.

## Any distribution

Jigs runs on Arch and Arch-based systems, Debian and Ubuntu, Fedora, openSUSE, and image-based systems such as Bazzite
(Flathub only). Elsewhere than Arch, a jig is listed when it has a Flathub app or names its packages for that
distro; package names are never guessed. Arch has by far the most coverage. The other distros are tested only with
stand-in package managers (`test/policy.sh`), not yet on real installs.

    bash install.sh              # build and install from a checkout; --no-gui without Qt 6.8

## What you're trusting

| Shown as | What it is | To install |
|---|---|---|
| (nothing) | the distro's own signed repos, or settings that come with Jigs | as usual |
| ✓ Verified publisher | Flathub, published by the app's developer | as usual |
| ⚠ Third party | another package repo, a community Flathub build, a signed project release, a source build | tick the box, or `--allow-third-party` |
| ⚠ Vendor download | an `x86/` script: the app straight from its maker | you read and run it |
| ✖ Unsigned | a repo or remote that doesn't check signatures, or an unsigned release | refused |

The distro's repos come first. When only another repo has an app, a verified Flathub build is preferred. New jigs
are reviewed as [CONTRIBUTING.md](CONTRIBUTING.md) says.

The compatibility command `arch-apps` will be removed in a later release.

The useful installers from CachyOS, Omarchy and Bazzite, for Arch Linux and Arch Linux ARM on laptops, in one app.
Each one is readable before it runs: the app shows the exact commands for this computer first, and does nothing
until you agree.

It's the second half of [bootaarch](https://github.com/thinhammer/bootaarch). That one installs the system and a
lean Plasma desktop; this one adds everything else. It also works on any Arch-based system with KDE Plasma, Omarchy
or CachyOS, on aarch64 and x86_64.

## How it's built

Three layers, each one readable on its own:

| Layer | What it is |
|---|---|
| `catalog/items/*.sh` | One short bash file per item: name, summary, which project's installer it follows, its packages or Flathub app, and any extra steps. |
| `catalog/lib.sh` | The steps every item shares: installing from the repos or Flathub, printing each command before it runs, planning without running. |
| `bin/jigs` | A command-line tool that does it: `list`, `show`, `plan`, `install`, `remove`, `run`. |
| `jigs-gui` | A Qt 6 / QML window over `bin/jigs`. It installs nothing itself: it runs the tool and shows what it prints. |

    jigs list                          # every item, where it comes from here, installed or not
    jigs show sunshine                 # the item's file
    jigs plan install sunshine steam   # every command it would run, as root and as you
    jigs install sunshine steam        # do it (asks for your password once)

## Where each item's software comes from

An item lists its packages, a Flathub app, or both. On each computer the tool checks, at the time it runs:

1. **This system's repos** (Arch Linux or Arch Linux ARM, plus `[omarchy]` or `[cachyos]` where configured). pacman
   checks every signature. The install also updates the rest of the system (`pacman -Syu`), because Arch doesn't
   support adding packages to an out-of-date system.
2. **Flathub**, when the repos don't have it for this machine. Flatpak and the Flathub remote are set up first if
   they aren't already.
3. Otherwise the card says it isn't available for this computer (Discord or Spotify on ARM, for example), and
   offers nothing.

A few items run their own steps (a GitHub release checked against its `SHA256SUMS`, a config file, a service). Those
steps are in the item's file, and "What it runs" shows the whole file.

## What's in it

| Category | Items | Following |
|---|---|---|
| thinhammer tools | AI agents widget, Battery widget, Screensavers, Shrew (system monitor that watches the kernel log for the problems seen on the Zenbook A16), Fixtures for Plasma (Agents, Power, Tailscale) | thinhammer projects: [shrew](https://github.com/thinhammer/shrew), [fixtures](https://github.com/thinhammer/fixtures) |
| Streaming | Sunshine, virtual monitor for Sunshine, Moonlight, Tailscale | Bazzite's `ujust setup-sunshine` (the virtual monitor is its Plasma scripts), Omarchy |
| Gaming | Steam, Heroic, RetroArch, gaming tools (MangoHud, Gamescope, GameMode), Xbox controllers | Omarchy's gaming installers, CachyOS, Bazzite |
| AI & agents | Claude Code; on the Zenbook A16, Hexagon NPU | Omarchy's `omarchy-install-ai-cli`; Omarchy's `fastrpc` and A16 firmware with bootaarch's driver fix |
| Apps | Flatpak + Flathub, Firefox, LibreOffice, VLC, OBS, Obsidian, Signal, KeePassXC, LocalSend, KDE Connect | CachyOS's package installer, Omarchy |
| Development | VS Code, Zed, mise, Docker | Omarchy's editor and dev-env installers |
| System | Snapshots before updates (snapper + limine-snapper-sync + Btrfs Assistant), freeze protection (systemd-oomd), browser profiles in RAM, AUR helper, virtual machines (virt-manager + libvirt + QEMU; ARM guests on ARM laptops) | Omarchy, CachyOS Hello's tweaks, Arch Wiki |
| Fixes | Update everything, remove pacman's lock, reset keyrings, remove unneeded packages, clear old packages | CachyOS Hello's fixes, Bazzite's `ujust update` |

## Items for one laptop

An item made for particular hardware has a `for_this_machine` step (`catalog/lib.sh`). On other computers it isn't
listed, and installing it is refused; removing it always works.

**Hexagon NPU (Zenbook A16)** (`catalog/items/hexagon-npu.sh`) is the first. It sets up the A16's NPU for programs
such as llama.cpp's Hexagon backend:

- `fastrpc` from [omarchy]: Qualcomm's FastRPC library, its `cdsprpcd` service, and the `fastrpc` group that may open
  the NPU, which your account joins. Its patches make the A16's "Queue Monitor" DSP firmware work.
- `asus-zenbook-a16-firmware`: from 1.312.4500.0-6 it has the NPU's DSP shells. Until [omarchy] publishes that
  version, programs can't start on the NPU (error `0x8000054f`).
- `fastrpc-reclaim-dkms`, built on your computer from
  [bootaarch's `packages/fastrpc-reclaim-dkms`](https://github.com/thinhammer/bootaarch/tree/main/packages/fastrpc-reclaim-dkms)
  at a pinned commit: a fix to the kernel's FastRPC driver, so a program interrupted while the NPU works for it
  (Ctrl-C, a timeout) no longer leaks its NPU memory until the next reboot. It builds only for kernel 7.3.6; on
  another kernel the stock driver is used until the package is updated.

Restart after installing it. Shrew's GPU & NPU page shows whether your apps can reach the NPU.

## Root

The steps that need root run in one call: `sudo` in a terminal, or `pkexec` from the app, which asks for your
password once (polkit `auth_admin_keep`, `data/com.thinhammer.jigs.policy`). As root, the tool only runs
items from the catalog installed next to it, or from a downloaded catalog that passed the checks below.

## Releases

The app is released as packages on GitHub (tags `v0.1.0.rN`, with `SHA256SUMS`). The aarch64 package is built on an
Arch Linux ARM machine (`cd packaging && makepkg`) and the release is published with it; publishing starts the
**x86_64 package** workflow, which builds that package in Arch's official container, installs and checks it, and adds
it and its line in `SHA256SUMS` to the release. Catalog releases (`catalog-*` tags, below) are separate: they update
installed apps' items without a new package.

## Catalog updates

The catalog (`catalog/`: the items and `lib.sh`) can be updated without a new version of the app: **Update catalog**
in the app, or `jigs update` in a terminal. Nothing is downloaded until you ask.

**What it does.** It fetches the catalog releases from this repository: git tags named `catalog-YYYY.MM.DD`, and
nothing else. It takes the newest, checks it, and unpacks its `catalog/` and `x86/` into `/var/lib/arch-apps/current`.
The catalog it replaces is kept in `/var/lib/arch-apps/previous`, so the app can show what changed.

**Why it asks for your password.** Items run as root when you install them. If the catalog were kept somewhere your
account can write to, any program running as you could change an item and have it run as root at your next install.
So it's kept where only root can write, and writing there needs root. Before using a downloaded catalog, the tool
checks that every file in it is owned by root, writable by no one else, and not a link. If not, it uses the catalog
that came with the app.

**Why it's trusted.** Each catalog release is a tag signed with the project's catalog key, an SSH key used only for
this. Its public half ships with the app (`data/catalog-signers`, installed as `/usr/share/jigs/catalog-signers`).
A tag that isn't signed, or is signed with any other key, is refused, and so is anything changed after signing, because
the signature covers the commit and with it every file. The download also has to be in the catalog format this app
runs (`catalog/FORMAT`), and it's never older than the catalog in use. If any check fails, nothing changes.

**What changed.** After an update the app lists what's new, changed or removed. New and changed items are marked, and
"What it runs" shows the change. `jigs status` and `jigs diff ITEM` show the same in a terminal.

**Going back.** `sudo rm -rf /var/lib/arch-apps` returns to the catalog that came with the app.

**Signing project releases.** `release_package` installs from a GitHub release only if its `SHA256SUMS` is signed
(`data/release-signers`). On each release of Shrew or Fixtures, run `tools/sign-release.sh SHA256SUMS` and upload
`SHA256SUMS.sig` with it.

**Making a release** (maintainers): commit the catalog changes, run `python3 -I tools/check-catalog.py` and
`bash test/policy.sh`, then sign and push a tag from that commit:

    git -c gpg.format=ssh -c user.signingkey=~/.ssh/arch-apps-catalog tag -s catalog-2026.12.15 -m "Catalog 2026.12.15"
    git push origin catalog-2026.12.15

A change that older apps can't run (a new step in `lib.sh` that items use, say) raises the number in `catalog/FORMAT`
and the `FORMAT` in `bin/jigs` together; apps that run the old format keep their catalog until they're updated.

## Build and run

    cmake -S . -B build && cmake --build build
    build/jigs-gui                     # uses bin/jigs and catalog/ from this checkout
    bash test/policy.sh                # the trust rules; changes nothing

For development, `JIGS_SCREENSHOT=shot.png QT_QPA_PLATFORM=offscreen build/jigs-gui` saves the window
once the catalog has loaded, then quits (`JIGS_SCREENSHOT_CATEGORY=Streaming` picks the page).

## Tests

`test/vm-apps.py` installs, runs and removes items inside a VM installed by bootaarch's VM test, never on the
computer running it.

## Trademarks

Jigs is an independent project. It is not affiliated with, sponsored or endorsed by Arch Linux, Arch Linux ARM,
Omarchy, Basecamp, CachyOS, Bazzite, Flathub or the makers of the apps in its catalog. Their names appear here only
to say where an app or an install method comes from, and belong to their owners.

## Credits

- Bazzite (`ublue-os/bazzite`, Apache-2.0): the virtual monitor scripts in `catalog/files/`, changed as their
  headers say. The license is `catalog/files/LICENSE-bazzite-Apache-2.0`.
- Omarchy (`omacom/omarchy`) and CachyOS (`CachyOS/CachyOS-Welcome`, `CachyOS/packageinstaller`): the choice of
  items and their steps, written again here, with each item naming its source.

## Packaging and the first login

`packaging/PKGBUILD` builds the package from this checkout (`cd packaging && makepkg`). bootaarch's image build
does that and puts the package on its USB stick; the installer adds it to the new system. The package installs
`/etc/xdg/autostart/com.thinhammer.jigs-welcome.desktop`, which runs `jigs-gui --welcome` at login: the
first time, it opens with a welcome banner and writes `~/.config/arch-apps/welcome-shown`; after that it exits
straight away. Delete that file to see the welcome again.

`docs/SOURCES.md` lists, by type (Gaming split into stores and launchers, emulators, games and tools; then
streaming, browsers, communication and so on), everything CachyOS, Omarchy and Bazzite offer to install plus widely
used apps none of them list (Prism Launcher, the major emulators, Vesktop...), and what of each runs on Arch Linux
ARM: natively from the repos or a Flathub ARM build, or x86 only. x86-only apps carry a judgment of whether they'd
likely run through FEX-Emu (Electron, Qt and .NET apps usually; emulators with their own JIT, kernel drivers and
anti-cheat not), and the native alternative. `tools/inventory.py` writes it. The catalog's 72 native items, in the same
types, are the ones that run natively.

## Where each item comes from

Every card, the review and `jigs plan` say in words where an item's files come from, as this system's pacman
would fetch them: Arch Linux ARM's own repos, Omarchy's package repo (an orange chip; named with the packages it
supplies and why: Arch Linux ARM doesn't package them, or this system lists `[omarchy]` first), Flathub, or a
project's GitHub releases. bootaarch lists Arch Linux ARM's repos first, so Omarchy's repo only fills gaps.
The purple "In Bazzite/CachyOS/Omarchy" chips say whose installer also offers the item.

## x86 apps on ARM: scripts you read and run

Some popular apps have no ARM build: Discord, Spotify, Slack, Zoom, Edge, Mojang's Minecraft launcher, osu!,
TeamSpeak and SteamCMD. Each is listed in its own category (Communication, Media, Browsers, Games, Gaming). On x86_64
it installs from Flathub like any other app. On ARM, while Flathub has no ARM build of it, its card is marked **x86**:
it runs through FEX-Emu (in System), from a script in `x86/`. When Flathub adds an ARM build, the item uses it instead,
as Chrome's now does. SteamCMD and FEX-Emu are listed on ARM only.

Jigs shows those scripts with an "Open script" button and never runs them: read one, then run it yourself
(`bash x86/zoom.sh plan` first shows what it would do). They install for you only, under `~/.local/share/arch-apps/x86/`, need no root, check the vendor's
SHA-256 where one is published, and record every download's SHA-256 next to the app. `x86/lib.sh` explains the
layout, and why apps with a window use FEX's own Ubuntu 24.04 image (FEX_ROOTFS) rather than Omarchy's, which
leaves out x86 Mesa. Each script's header says how far it has been tested.
