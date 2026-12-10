# ARise Linux package repository

Arch Linux repository for **ARise Linux** (an Arch-based Hyprland distribution
with first-class Arabic support). Everything here is served by GitHub Pages at
<https://youssefabbasdev.github.io/arise-repo/x86_64>.

## Download the ISO

<https://github.com/YoussefAbbasDev/arise-repo/releases>

The image is split into two parts (GitHub's 2 GB per-asset limit). Reassemble,
check the checksum and verify the signature:

```bash
cat arise-iso-part00 arise-iso-part01 > ARise-Linux-x86_64.iso
gpg --verify SHA256SUMS.sig SHA256SUMS      # import the key first, see below
sha256sum -c SHA256SUMS --ignore-missing
```

On Windows, `assemble.ps1` from the release does the same thing.

Live credentials: `arise` / `arise` (passwordless sudo), installer: `sudo arise-install`.

## Add the repository

The repository is GPG-signed. Import the key once and locally sign it, then
add the repository to `/etc/pacman.conf`:

```bash
sudo pacman-key --add <(curl -fsSL https://youssefabbasdev.github.io/arise-repo/x86_64/arise-repo.gpg)
sudo pacman-key --lsign-key 09AA2863BA1F65C8DEE1DC6F2D6372D7FD01CD64
```

```ini
[arise-repo]
SigLevel = Required DatabaseOptional
Server = https://youssefabbasdev.github.io/arise-repo/x86_64
```

```bash
sudo pacman -Syy
sudo pacman -S arise-core arise-branding arise-installer
```

On an installed ARise system this is done for you: the key ships in
`/usr/share/arise/arise-repo.gpg` and `sudo arise-keyring` (re)trusts it.

Key fingerprint:

```
09AA 2863 BA1F 65C8 DEE1  DC6F 2D63 72D7 FD01 CD64
```

## Packages

| Package | Description |
|---|---|
| `arise-core` | `arise-theme`, `arise-update`, `arise-sync`, `arise-info`, `sddm-switcher` + colour schemes |
| `arise-branding` | `/etc/os-release`, GRUB/Plymouth theme, palette, fonts, wallpapers, default dotfiles (`/usr/share/arise/skel`), `arise-power`, `arise-mode`, `arise-secureboot`, `arise-keyring` |
| `arise-installer` | guided TUI installer (`arise-install`) with LUKS2 and a real Lite/Full package split |
| `arise-welcome` | first-run GTK app: shortcuts, space-saving tips, and its own uninstall command |
| `yay-bin` | AUR helper |
| `python-pywal` | vendored AUR dependency |
| `sddm-astronaut-theme` | vendored AUR login theme |

`brave-bin` and `visual-studio-code-bin` are **not** hosted here (their
packages are hundreds of megabytes). They are built inside the ISO CI job,
shipped in the live image's local repo, and installed on the target by the
installer: Brave in both modes, Visual Studio Code in Full only.

## Install modes

The installer ships three lists in `/usr/share/arise/`:

- `target-minimal.txt` — the shared base (Lite is exactly this)
- `target-full.txt` — added only for Full: LibreOffice, Audacious, CUPS,
  Timeshift, fwupd, btop, yazi, zoxide, Node.js, npm, Python
- `target-lite.txt` — a safety net: nothing in it may land on a Lite system

## Layout

```
x86_64/          repository (database, packages, signatures, serve by Pages)
pkgbuilds/       PKGBUILDs and sources
vendor/          third-party prebuilt packages (AUR)
iso/             archiso profile tarball + ISO-only extra packages
repo-build.sh    rebuild the whole repository (and sign it when SIGN_KEY is set)
```

## Building

```bash
./repo-build.sh
```

Requires `base-devel`. Set `SIGN_KEY=/path/to/private.asc` to sign every
package and the database (the CI does this with the `GPG_PRIVATE_KEY` secret).
Without it the repository is still built, just unsigned.

## Releasing

The ISO is built by `.github/workflows/iso.yml` from `iso/profile.tar.gz`,
published as split release assets, and `SHA256SUMS`/`SHA256SUMS.sig` are
attached for verification.

## URLs

- Website: <https://arise-linux.vercel.app/>
- Releases: <https://github.com/YoussefAbbasDev/arise-repo/releases>
- Repo: <https://youssefabbasdev.github.io/arise-repo/x86_64>
