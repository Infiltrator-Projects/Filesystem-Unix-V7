#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Verify the offline example in an empty directory and package only the book.
set -eu
version=$(cat VERSION)
dpkg --validate-version "$version"
doc=docs/Unix-V7.pdf
cmp "$doc" preview/Filesystem-Unix-V7.pdf
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
pdfinfo "$doc" | grep -E '^Pages:[[:space:]]+52$'
pdftotext "$doc" "$work/manual.txt"
grep -Fq "Version $version" "$work/manual.txt"
grep -Fq "An independent formatter" "$work/manual.txt"
pdfdetach -save 1 -o "$work/workshop.zip" "$doc"
(
    cd "$work"
    echo "2483d10ffd0575d752db7ac44e32be00acb80dae781a42eeedb7464102db6ca4  workshop.zip" | sha256sum -c -
    mkdir study
    cd study
    unzip -q ../workshop.zip
    sh run.sh
    cmp fresh.img empty.img
    python3 construct.py example
    cmp example.img specimen.img
)
pkg=infiltrator-manual-unix-v7
path=System/Resources/Documentation/Filesystem-Unix-V7.pdf
mkdir -p "$work/root/DEBIAN" dist
install -Dm644 "$doc" "$work/root/$path"
cat > "$work/root/DEBIAN/control" <<EOF
Package: $pkg
Version: $version
Architecture: all
Maintainer: Infiltrator Projects <noreply@infiltrator-projects.invalid>
Section: doc
Priority: optional
Description: Seventh Edition Unix filesystem engineering handbook
 Offline format description, example volumes and implementation laboratory.
 Installs one PDF. No filesystem driver or runtime module is installed.
EOF
deb="dist/infiltrator-manual-unix-v7_${version}_all.deb"
dpkg-deb --root-owner-group --build "$work/root" "$deb"
test "$(dpkg-deb -f "$deb" Package)" = "$pkg"
test "$(dpkg-deb -f "$deb" Version)" = "$version"
test "$(dpkg-deb -f "$deb" Architecture)" = all
test "$(dpkg-deb --fsys-tarfile "$deb" | tar -tf - | grep -v '/$')" = "./$path"
dpkg-deb -x "$deb" "$work/check"
cmp "$doc" "$work/check/$path"
