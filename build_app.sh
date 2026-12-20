#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

echo "[1/4] Compiling EnclaveDrop release binary..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/EnclaveDrop"
APP_DIR="$ROOT_DIR/dist/EnclaveDrop.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/EnclaveDrop"
chmod +x "$MACOS_DIR/EnclaveDrop"

echo "[2/4] Bundling macOS AppIcon.icns..."
if [[ -f "$ROOT_DIR/assets/AppIcon.icns" ]]; then
    cp "$ROOT_DIR/assets/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
elif [[ -f "$ROOT_DIR/assets/icon-master-1024.png" ]]; then
    swift "$ROOT_DIR/scripts/build_icons.swift" "$ROOT_DIR/assets/icon-master-1024.png" "$ROOT_DIR/assets"
    cp "$ROOT_DIR/assets/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
else
    echo "Error: Missing assets/AppIcon.icns and assets/icon-master-1024.png" >&2
    exit 1
fi

echo "[3/4] Writing Info.plist..."
cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>EnclaveDrop</string>
    <key>CFBundleExecutable</key>
    <string>EnclaveDrop</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.enclavedrop.macos</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>EnclaveDrop</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSLocalNetworkUsageDescription</key>
    <string>EnclaveDrop operates 100% offline over your local Wi-Fi or hotspot to transfer encrypted files between your Mac and mobile devices without ever connecting to the internet.</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>All Files and Folders</string>
            <key>CFBundleTypeRole</key>
            <string>Viewer</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.item</string>
                <string>public.data</string>
                <string>public.content</string>
                <string>public.folder</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

echo "[4/4] Ad-hoc signing EnclaveDrop.app..."
codesign --force --deep --sign - "$APP_DIR"

echo "Done! Built native app at: $APP_DIR"
