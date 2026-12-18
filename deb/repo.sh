#!/usr/bin/env bash
# Builds a signed apt repository (suite "stable", component "main") from the .deb files in a directory.
# Usage: deb/repo.sh DIR_WITH_DEBS OUTPUT_DIR   (signs with the default key of the gpg keyring)
set -euo pipefail
debs=$(realpath "$1")
out=$(realpath -m "$2")
mkdir -p "$out/pool/main" "$out/dists/stable/main/binary-all" "$out/dists/stable/main/binary-amd64" "$out/dists/stable/main/binary-arm64"
cp "$debs"/*.deb "$out/pool/main/"
cd "$out"
apt-ftparchive packages pool/main > dists/stable/main/binary-all/Packages
for arch in all amd64 arm64; do
  [[ $arch = all ]] || cp dists/stable/main/binary-all/Packages dists/stable/main/binary-$arch/Packages
  gzip -9kf dists/stable/main/binary-$arch/Packages
done
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin=keyshroud \
  -o APT::FTPArchive::Release::Label=keyshroud \
  -o APT::FTPArchive::Release::Suite=stable \
  -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Architectures="all amd64 arm64" \
  -o APT::FTPArchive::Release::Components=main \
  release dists/stable > dists/stable/Release.new
mv dists/stable/Release.new dists/stable/Release
gpg --batch --yes --clearsign -o dists/stable/InRelease dists/stable/Release
gpg --batch --yes --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
gpg --export > keyshroud.gpg
