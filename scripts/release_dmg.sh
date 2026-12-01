#!/usr/bin/env zsh
set -euo pipefail

# VORTEX (MacCleaner) Direct-Distribution Release Script
# Usage:
#   ./scripts/release_dmg.sh                 # Full Developer ID + Notarized release
#   ./scripts/release_dmg.sh --beta-unsigned # Ad-hoc signed beta DMG (no Developer ID required)
# Prerequisites for full release:
#   1. Apple Developer ID Application certificate installed in Keychain
#   2. Notarytool keychain profile created:
#      xcrun notarytool store-credentials "vortex-notary" --apple-id "you@domain.com" --team-id "9T72QAP2F7" --password "app-specific-password"

BETA_UNSIGNED=false
if [[ "${1:-}" == "--beta-unsigned" ]]; then
  BETA_UNSIGNED=true
fi

APP_NAME="MacCleaner"
SCHEME="MacCleaner"
PROJECT="MacCleaner.xcodeproj"
BUILD_DIR="build/release"
ARCHIVE_PATH="$BUILD_DIR/$APP_NAME.xcarchive"
EXPORT_DIR="$BUILD_DIR/export"
APP_PATH="$EXPORT_DIR/$APP_NAME.app"
ZIP_PATH="$BUILD_DIR/$APP_NAME.zip"
if [[ "$BETA_UNSIGNED" == "true" ]]; then
  DMG_PATH="$BUILD_DIR/VORTEX-beta.dmg"
else
  DMG_PATH="$BUILD_DIR/VORTEX.dmg"
fi
NOTARY_PROFILE="${NOTARY_PROFILE:-vortex-notary}"
SIGN_IDENTITY="${SIGN_IDENTITY:-Developer ID Application}"

rm -rf "$BUILD_DIR"
mkdir -p "$EXPORT_DIR"

echo "==> 1. Archiving Release build..."
if [[ "$BETA_UNSIGNED" == "true" ]]; then
  xcodebuild archive \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Release \
    -archivePath "$ARCHIVE_PATH" \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGNING_REQUIRED=NO \
    ENABLE_HARDENED_RUNTIME=YES \
    ENABLE_APP_SANDBOX=NO
else
  xcodebuild archive \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Release \
    -archivePath "$ARCHIVE_PATH" \
    ENABLE_HARDENED_RUNTIME=YES \
    ENABLE_APP_SANDBOX=NO
fi

echo "==> 2. Extracting .app from archive..."
cp -R "$ARCHIVE_PATH/Products/Applications/$APP_NAME.app" "$APP_PATH"

if [[ "$BETA_UNSIGNED" == "true" ]]; then
  echo "==> 3. Ad-hoc signing beta build..."
  codesign --force --deep --sign - "$APP_PATH"
  codesign --verify --deep --strict --verbose=2 "$APP_PATH"
  echo "==> 4-6. Skipping Apple Notarization (--beta-unsigned)"
else
  echo "==> 3. Signing with Hardened Runtime ($SIGN_IDENTITY)..."
  codesign --force --deep --options runtime --timestamp \
    --sign "$SIGN_IDENTITY" \
    "$APP_PATH"

  codesign --verify --deep --strict --verbose=2 "$APP_PATH"

  echo "==> 4. Creating ZIP for Apple Notarization..."
  ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

  echo "==> 5. Submitting to Apple Notary Service..."
  xcrun notarytool submit "$ZIP_PATH" \
    --keychain-profile "$NOTARY_PROFILE" \
    --wait

  echo "==> 6. Stapling notarization ticket..."
  xcrun stapler staple "$APP_PATH"
  spctl --assess --type execute --verbose=2 "$APP_PATH"
fi

echo "==> 7. Packaging DMG..."
if command -v create-dmg >/dev/null 2>&1; then
  create-dmg \
    --volname "VORTEX" \
    --window-pos 200 120 \
    --window-size 600 400 \
    --icon-size 100 \
    --icon "$APP_NAME.app" 175 190 \
    --app-drop-link 425 190 \
    "$DMG_PATH" \
    "$EXPORT_DIR"
else
  hdiutil create -volname "VORTEX" -srcfolder "$APP_PATH" -ov -format UDZO "$DMG_PATH"
fi

echo "==> Done! Release artifact: $DMG_PATH"
