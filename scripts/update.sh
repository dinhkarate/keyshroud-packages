#!/usr/bin/env bash
# Points every package definition in this repository at one npm release of keyshroud.
# Usage: scripts/update.sh VERSION [SHA256_OF_THE_WINDOWS_INSTALLER]
# Without the second argument the Windows files (winget) keep their installer hash.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$1
exe_sha=${2:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "not a version: $version" >&2; exit 2; }

url="https://registry.npmjs.org/keyshroud/-/keyshroud-$version.tgz"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl -fsSL -o "$tmp" "$url"
sha256=$(sha256sum "$tmp" | cut -d' ' -f1)
sri="sha512-$(openssl dgst -sha512 -binary "$tmp" | base64 -w0)"
# The registry's own record of the tarball must agree with what was downloaded.
test "$sri" = "$(curl -fsSL "https://registry.npmjs.org/keyshroud/$version" | python3 -c 'import json,sys; print(json.load(sys.stdin)["dist"]["integrity"])')"

echo "$version" > VERSION

# Nix
printf '{\n  "version": "%s",\n  "url": "%s",\n  "hash": "%s"\n}\n' "$version" "$url" "$sri" > nix/source.json

# Scoop
sed -i -E "s|^(    \"version\": )\".*\"|\1\"$version\"|; s|^(    \"url\": )\".*\"|\1\"$url\"|; s|^(    \"hash\": )\".*\"|\1\"$sha256\"|" bucket/keyshroud.json

# AUR
sed -i -E "s|^pkgver=.*|pkgver=$version|; s|^pkgrel=.*|pkgrel=1|; s|^sha256sums=.*|sha256sums=('$sha256')|" aur/PKGBUILD
sed -i -E "s|^(\tpkgver = ).*|\1$version|; s|^(\tpkgrel = ).*|\11|; s|^(\tsource = ).*|\1keyshroud-$version.tgz::$url|; s|^(\tnoextract = ).*|\1keyshroud-$version.tgz|; s|^(\tsha256sums = ).*|\1$sha256|" aur/.SRCINFO

# Chocolatey (the installer is inside the package, so only the version changes)
sed -i -E "s|<version>.*</version>|<version>$version</version>|" choco/keyshroud.nuspec

# winget
if [[ -n $exe_sha ]]; then
  rm -rf winget/manifests
  dir=winget/manifests/d/dinhkarate/keyshroud/$version
  mkdir -p "$dir"
  for f in winget/templates/*.yaml; do
    sed "s|@VERSION@|$version|g; s|@SHA256@|${exe_sha^^}|g; s|@DATE@|$(date -u +%F)|g" "$f" > "$dir/$(basename "$f")"
  done
fi
echo "keyshroud $version: tarball sha256 $sha256"
