#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${1:-1.0.0}"

./build_app.sh

APP_PATH="$ROOT_DIR/dist/EnclaveDrop.app"
DMG_STAGING="$(mktemp -d)"
DMG_NAME="EnclaveDrop-v${VERSION}-macOS.dmg"
ZIP_NAME="EnclaveDrop-v${VERSION}-macOS.zip"
DMG_PATH="$ROOT_DIR/dist/$DMG_NAME"
ZIP_PATH="$ROOT_DIR/dist/$ZIP_NAME"
SUMS_PATH="$ROOT_DIR/dist/SHA256SUMS.txt"

cleanup() {
    rm -rf "$DMG_STAGING"
}
trap cleanup EXIT

rm -f "$DMG_PATH" "$ZIP_PATH" "$SUMS_PATH"

echo "[1/3] Creating macOS drag-to-Applications DMG ($DMG_NAME)..."
cp -R "$APP_PATH" "$DMG_STAGING/EnclaveDrop.app"
ln -s /Applications "$DMG_STAGING/Applications"

hdiutil create \
    -volname "EnclaveDrop" \
    -srcfolder "$DMG_STAGING" \
    -ov \
    -format UDZO \
    "$DMG_PATH" >/dev/null

echo "[2/3] Creating release ZIP archive ($ZIP_NAME)..."
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$ZIP_PATH"

echo "[3/3] Generating SHA256SUMS.txt..."
(
    cd "$ROOT_DIR/dist"
    shasum -a 256 "$DMG_NAME" "$ZIP_NAME" > "SHA256SUMS.txt"
)

echo "Release artifacts ready in $ROOT_DIR/dist/:"
cat "$SUMS_PATH"
