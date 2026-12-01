#!/bin/bash
# Packages the app built by build-app.sh into a drag-to-Applications disk image for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/ProperBar.app"
[ -d "$APP" ] || { echo "Run ./scripts/build-app.sh first." >&2; exit 1; }
codesign --verify --strict "$APP"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")
DMG="build/ProperBar-$VERSION.dmg"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

cp -R "$APP" "$stage/"
ln -s /Applications "$stage/Applications"
rm -f "$DMG"
hdiutil create -volname "ProperBar $VERSION" -srcfolder "$stage" -format UDZO -fs HFS+ "$DMG" >/dev/null
shasum -a 256 "$DMG"
