#!/bin/bash
# Builds Lexi and packages it into a distributable Lexi.app (no Xcode needed).
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Lexi"
APP_DIR="$APP_NAME.app"
RELEASE_BIN=".build/release/$APP_NAME"

echo "==> Building $APP_NAME (release)…"
swift build -c release

echo "==> Assembling ${APP_DIR}…"
rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

cp "${RELEASE_BIN}" "${APP_DIR}/Contents/MacOS/${APP_NAME}"
cp "Resources/Info.plist" "${APP_DIR}/Contents/Info.plist"

# Optional custom app icon (drop an AppIcon.icns into Resources/ to use it).
if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" \
        "${APP_DIR}/Contents/Info.plist" 2>/dev/null || true
fi

echo "==> Ad-hoc signing (so it runs after being copied to another Mac)…"
codesign --force --deep --sign - "${APP_DIR}"

echo ""
echo "✅ Done:  $(pwd)/${APP_DIR}"
echo "   运行:  open \"${APP_DIR}\"   (或在 Finder 双击)"
