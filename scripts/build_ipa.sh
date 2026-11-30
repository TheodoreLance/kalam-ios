#!/usr/bin/env bash
set -euo pipefail

# Builds an unsigned Release .ipa ready to sideload via SideStore or AltStore.
# SideStore/AltStore will re-sign the .ipa (and rewrite App Group entitlements)
# with your personal Apple ID automatically on install.

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
ARCHIVE_PATH="$BUILD_DIR/Kalam.xcarchive"
PAYLOAD_DIR="$BUILD_DIR/Payload"
IPA_PATH="$BUILD_DIR/Kalam.ipa"

if ! command -v xcodebuild >/dev/null 2>&1 || ! xcodebuild -version >/dev/null 2>&1; then
  echo "Error: Full Xcode is required (install Xcode from the Mac App Store, then run:"
  echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer)"
  exit 1
fi

rm -rf "$BUILD_DIR"
mkdir -p "$PAYLOAD_DIR"

echo "==> Building Release archive (unsigned, for SideStore/AltStore re-signing)..."
xcodebuild archive \
  -project "$PROJECT_DIR/Kalam.xcodeproj" \
  -scheme Kalam \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE_PATH" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

echo "==> Packaging Kalam.ipa (with ad-hoc embedded App Group entitlements for SideStore/AltStore)..."
cp -R "$ARCHIVE_PATH/Products/Applications/Kalam.app" "$PAYLOAD_DIR/Kalam.app"

APP_GROUP_ID="group.com.kalam.arabicvault"
MAIN_ENT="$BUILD_DIR/Kalam.resolved.entitlements"
WIDGET_ENT="$BUILD_DIR/KalamWidgets.resolved.entitlements"
sed "s/\$(APP_GROUP_ID)/$APP_GROUP_ID/g" "$PROJECT_DIR/Kalam/Kalam.entitlements" > "$MAIN_ENT"
sed "s/\$(APP_GROUP_ID)/$APP_GROUP_ID/g" "$PROJECT_DIR/KalamWidgets/KalamWidgets.entitlements" > "$WIDGET_ENT"

codesign --force --sign - --entitlements "$WIDGET_ENT" \
  "$PAYLOAD_DIR/Kalam.app/PlugIns/KalamWidgets.appex"
codesign --force --sign - --entitlements "$MAIN_ENT" \
  "$PAYLOAD_DIR/Kalam.app"

(cd "$BUILD_DIR" && zip -qry "$IPA_PATH" Payload)

echo ""
echo "Success! Created: $IPA_PATH"
echo "AirDrop Kalam.ipa to your iPhone and open it in SideStore or AltStore."
