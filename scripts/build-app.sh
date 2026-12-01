#!/bin/bash
# Builds build/ProperBar.app.
# Releases are signed in GitHub Actions (.github/workflows/release.yml) with the identity kept in the repo secrets,
# which sets SIGN_IDENTITY and SIGN_KEYCHAIN. Without them the app gets an ad-hoc signature, which is fine for trying
# a change locally, but macOS ties the Accessibility / Screen Recording grants to the signature: an ad-hoc build asks
# for them again, and does not share them with the released app.
set -euo pipefail
cd "$(dirname "$0")/.."

source scripts/env.sh

swift build -c release

APP="build/ProperBar.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/ProperBar "$APP/Contents/MacOS/ProperBar"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

codesign --force --sign "${SIGN_IDENTITY:--}" ${SIGN_KEYCHAIN:+--keychain "$SIGN_KEYCHAIN"} "$APP"
echo "Built $APP (signed by ${SIGN_IDENTITY:-ad-hoc signature})"
