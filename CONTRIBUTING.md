# Adding or changing a jig

A jig runs on other people's computers, some of it as root. So every change is read by a maintainer before it
reaches anyone, and it reaches them only in a catalog release that the maintainer signs.

## What gets accepted

Where the software comes from, in order of preference:

1. **The distro's own repos** (`PACKAGES`, and `PACKAGES_apt`, `PACKAGES_dnf`, `PACKAGES_zypper` where the name is
   certain; check it, don't guess).
2. **Flathub** (`FLATPAK`), ideally published by the app's own developer.
3. **Another signed package repo** already configured on the system. Jigs flags it.
4. **A signed release** of a project (`release_package`), or a **build from a pinned commit**. Flagged.
5. **A vendor's download**, only as an `x86/` script the user reads and runs. Flagged; checked against the vendor's
   checksum where there is one.

Refused: unsigned packages or repos, turning off signature, checksum or certificate checks, adding repos or keys,
piping a download into a shell, and `eval`. `tools/check-catalog.py` refuses these automatically. It catches
mistakes, not someone determined to hide something: reading the change is the real check.

## Before you open a pull request

    python3 -I tools/check-catalog.py
    bash test/policy.sh
    bin/jigs plan install YOUR-JIG
    bin/jigs plan remove YOUR-JIG

Then install, start and remove it on a real system or a VM, and say in the pull request which one.

## Review (maintainers)

- Read every line that changed, including `catalog/lib.sh` and `catalog/files/`.
- Does each step print what it does (`run`, `write`)? Does `plan` show the same as the install does?
- Does remove undo what install did?
- Is the source named in `FROM`, and is its license kept if anything was copied from it?
- A change to `tools/check-catalog.py`, `catalog/lib.sh`, `bin/jigs`, `data/` or `.github/` changes the rules
  themselves: read it on its own.

Release only what passed: see "Catalog updates" in the README.
