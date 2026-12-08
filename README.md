# ARise Linux package repository

Arch Linux repository for **ARise Linux** (an Arch-based Hyprland distribution).

## Add the repository

Append to `/etc/pacman.conf`:

```ini
[arise-repo]
SigLevel = Optional TrustAll
Server = https://youssefabbasdev.github.io/arise-repo/x86_64
```

Then:

```bash
sudo pacman -Syy
sudo pacman -S arise-core arise-branding arise-installer
```

> The repository is currently **unsigned**. Once signing is set up the `SigLevel`
> line becomes `Required DatabaseOptional`.

## Packages

| Package | Description |
|---|---|
| `arise-core` | `arise-theme`, `arise-update`, `arise-sync`, `arise-info`, `sddm-switcher` + colour schemes |
| `arise-branding` | `/etc/os-release`, GRUB theme, palette, default dotfiles (`/usr/share/arise/skel`) |
| `arise-installer` | guided TUI installer (`arise-install`) |
| `python-pywal` | vendored AUR dependency |
| `sddm-astronaut-theme` | vendored AUR login theme |

## Layout

```
x86_64/          repository (database + packages, served by GitHub Pages)
pkgbuilds/       PKGBUILDs and sources
vendor/          third-party prebuilt packages (AUR)
repo-build.sh    rebuild the whole repository
```

## Building

```bash
./repo-build.sh
```

Requires `base-devel`, and optionally `dialog`, `arch-install-scripts`
(for the installer's runtime dependencies check).

## Releasing

`../arise-live/release.sh` builds the ISO and writes `SHA256SUMS`.
The ISO itself is published on the releases page, not in this repository.

## URLs

- Website: <https://arise-linux.vercel.app/>
- Repo: <https://youssefabbasdev.github.io/arise-repo/x86_64>
