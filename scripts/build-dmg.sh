#!/bin/zsh
# Requires Xcode and uv. Uses the same signing identity as build-app.sh.
set -euo pipefail
cd "${0:A:h:h}"

./scripts/build-app.sh --release
app=dist/bzkeeb.app
version="$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
arch="$(lipo -archs "$app/Contents/MacOS/bzkeeb")"
name="bzkeeb-$version-$arch.dmg"

mkdir -p .build/dmg
swift scripts/dmg-background.swift .build/dmg
uv tool run --from dmgbuild==1.6.7 dmgbuild -s scripts/dmg-settings.py bzkeeb ".build/dmg/$name"
hdiutil verify ".build/dmg/$name"
mv ".build/dmg/$name" "dist/$name"
shasum -a 256 "dist/$name"
