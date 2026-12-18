#!/usr/bin/env bash
# Builds keyshroud_VERSION_all.deb from the npm tarball. The package holds the files npm would
# install; keyshroud has no runtime dependencies, so nodejs is all it needs.
# Usage: deb/build.sh VERSION OUTPUT_DIR
set -euo pipefail
version=$1
out=$(realpath "$2")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root=$work/keyshroud_${version}_all
mkdir -p "$root/DEBIAN" "$root/usr/lib/keyshroud" "$root/usr/bin" "$root/usr/share/doc/keyshroud"
curl -fsSL "https://registry.npmjs.org/keyshroud/-/keyshroud-$version.tgz" | tar -xz -C "$root/usr/lib/keyshroud" --strip-components=1
chmod -R u=rwX,go=rX "$root/usr/lib/keyshroud"
chmod 755 "$root/usr/lib/keyshroud/dist/cli.js"
ln -s ../lib/keyshroud/dist/cli.js "$root/usr/bin/keyshroud"
cp "$root/usr/lib/keyshroud/LICENSE" "$root/usr/share/doc/keyshroud/copyright"
size=$(du -sk "$root/usr" | cut -f1)
cat > "$root/DEBIAN/control" <<EOF
Package: keyshroud
Version: $version
Section: utils
Priority: optional
Architecture: all
Depends: nodejs (>= 18.19)
Suggests: libsecret-tools
Installed-Size: $size
Maintainer: dinhkarate <dinhkarate@users.noreply.github.com>
Homepage: https://keyshroud.dev
Description: Let AI coding agents use your secrets without ever seeing them
 keyshroud keeps API keys in an encrypted local vault (or Vaultwarden, or a
 team secret manager) and injects them into the commands an AI coding agent
 runs. Secret values that show up in tool output are replaced with
 <redacted:NAME> before the model reads them.
EOF
mkdir -p "$out"
dpkg-deb --root-owner-group -Zxz --build "$root" "$out/keyshroud_${version}_all.deb" >/dev/null
echo "$out/keyshroud_${version}_all.deb"
