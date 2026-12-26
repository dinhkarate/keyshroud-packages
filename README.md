# keyshroud packages

Ways to install [keyshroud](https://keyshroud.dev) other than `npm install -g keyshroud`.
Every package here is made from the npm release. The Windows installer (and the Chocolatey package,
which holds it) builds it into `keyshroud.exe`; the others hold its files unchanged and run them on
Node.js (18.19 or newer). A workflow follows the npm releases, so a new version arrives within a few hours.

| System | Install |
|---|---|
| macOS, Linux (Homebrew) | `brew install dinhkarate/tap/keyshroud` ([tap](https://github.com/dinhkarate/homebrew-tap)) |
| Debian, Ubuntu (apt) | see [apt](#apt) |
| Windows (Scoop) | `scoop bucket add keyshroud https://github.com/dinhkarate/keyshroud-packages`, then `scoop install keyshroud` |
| Windows (installer) | `keyshroud-VERSION-setup.exe` from the [latest release](https://github.com/dinhkarate/keyshroud-packages/releases/latest) |
| Nix | `nix run github:dinhkarate/keyshroud-packages`, or `nix profile install github:dinhkarate/keyshroud-packages` |
| Arch Linux | `aur/PKGBUILD` here: `makepkg -si` in a copy of that directory |

Not in a public catalogue yet: winget (`winget/manifests`), Chocolatey (`keyshroud.VERSION.nupkg`
in each release) and the AUR. Their definitions are built and tested here on every release.

## apt

```bash
curl -fsSL https://dinhkarate.github.io/keyshroud-packages/apt/keyshroud.gpg | sudo tee /usr/share/keyrings/keyshroud.gpg >/dev/null
echo "deb [signed-by=/usr/share/keyrings/keyshroud.gpg] https://dinhkarate.github.io/keyshroud-packages/apt stable main" | sudo tee /etc/apt/sources.list.d/keyshroud.list
sudo apt update && sudo apt install keyshroud
```

The package depends on `nodejs (>= 18.19)`: Debian 12 and Ubuntu 24.04 have it; on older systems
install Node.js from [NodeSource](https://github.com/nodesource/distributions) first. Signing key
fingerprint: `15EC 0985 4D0A 7461 2D22  C3F2 91A7 BAFB 6A68 9DC8`. A single `.deb` is attached to
each release as well.

## Windows

**Installer** (and Chocolatey): `keyshroud.exe`, the npm package built into the official Node.js
(a [single executable application](https://nodejs.org/api/single-executable-applications.html)), so
Node.js does not have to be installed. x64-compatible Windows only, installed for your user in
`%LOCALAPPDATA%\Programs\keyshroud`, on your PATH, without administrator rights. Open a new terminal
after installing. It works from cmd, PowerShell and Git Bash.

Upgrading does not close a running keyshroud. An MCP server hands its requests to the new version from
then on (one of 0.16.1 or older goes on as it is until your agent restarts), and a lock timer runs to
its end. Uninstalling while one runs leaves `bin\keyshroud.exe` (or a renamed
`bin\keyshroud-*.old`) behind: close your agents first, or delete the folder afterwards.

The installer is not code-signed, so Windows SmartScreen may ask before running it; its SHA-256 is
in `SHA256SUMS` of the release.

**Scoop** puts the npm package's files in your user profile and needs Node.js:
`scoop install nodejs-lts`.

Versions up to 0.16.1 of the installer and the Chocolatey package also need Node.js.

## How it is kept up to date

`.github/workflows/update.yml` runs every six hours. For a version of keyshroud on npm that has no
release here, it builds `keyshroud.exe`, the Windows installer and the Chocolatey package on a
Windows runner (installing, running and removing both, and upgrading the installer from 0.16.1, while
keyshroud runs, and with a failure on the way), builds the `.deb` and installs it on Debian, attaches the
files to a release, runs `scripts/update.sh` to point Nix, Scoop, the PKGBUILD and the winget
manifest at the new tarball, and rebuilds the signed apt repository on GitHub Pages.
`.github/workflows/test.yml` then installs from Nix, the PKGBUILD and Scoop.

The tarball is checked against the integrity value the npm registry records for it. keyshroud's own
releases are published from its repository with npm provenance.

Secrets of this repository: `APT_GPG_KEY` (signs the apt repository), and optionally
`CHOCO_API_KEY` and `AUR_SSH_KEY`: with them every run also puts the released version on Chocolatey
and the AUR if it is not there yet.

Problems with a package: [open an issue](https://github.com/dinhkarate/keyshroud-packages/issues).
keyshroud itself: [dinhkarate/keyshroud](https://github.com/dinhkarate/keyshroud).
