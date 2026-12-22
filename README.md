# keyshroud packages

Ways to install [keyshroud](https://keyshroud.dev) other than `npm install -g keyshroud`.
Every package here holds the files of the npm release, unchanged, and runs them on Node.js
(18.19 or newer). A workflow follows the npm releases, so a new version arrives within a few hours.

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

The installer and the Scoop package put the npm package's files in your user profile and a
`keyshroud.cmd` on your PATH; no administrator rights. They do not include or install Node.js:
`winget install OpenJS.NodeJS.LTS` or `scoop install nodejs-lts`. The installer is not code-signed,
so Windows SmartScreen may ask before running it; its SHA-256 is in `SHA256SUMS` of the release.

## How it is kept up to date

`.github/workflows/update.yml` runs every six hours. For a version of keyshroud on npm that has no
release here, it builds the Windows installer and the Chocolatey package on a Windows runner
(installing, running and removing both), builds the `.deb` and installs it on Debian, attaches the
files to a release, runs `scripts/update.sh` to point Nix, Scoop, the PKGBUILD and the winget
manifest at the new tarball, and rebuilds the signed apt repository on GitHub Pages.
`.github/workflows/test.yml` then installs from Nix, the PKGBUILD and Scoop.

The tarball is checked against the integrity value the npm registry records for it. keyshroud's own
releases are published from its repository with npm provenance.

Secrets of this repository: `APT_GPG_KEY` (signs the apt repository), and optionally
`CHOCO_API_KEY` and `AUR_SSH_KEY`, which make the workflow push to Chocolatey and the AUR.

Problems with a package: [open an issue](https://github.com/dinhkarate/keyshroud-packages/issues).
keyshroud itself: [dinhkarate/keyshroud](https://github.com/dinhkarate/keyshroud).
