#!/bin/bash
# Build /Applications/Victor Insomnia.app from this checkout.
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

APP_NAME="Victor Insomnia"
BUNDLE_ID="ro.victorrentea.victor-insomnia"
# APP_DIR=<path> builds somewhere else (tools/release.sh builds into dist/);
# UNIVERSAL=1 builds arm64 + x86_64; CODESIGN_IDENTITY=- signs ad-hoc.
APP_DIR="${APP_DIR:-/Applications/$APP_NAME.app}"
CONTENTS="$APP_DIR/Contents"
BUILD_CONFIG="release"

BUILD_TIMESTAMP=$(date "+%b %-d, %H:%M")
sed -i '' "s/static let time = .*/static let time = \"$BUILD_TIMESTAMP\"/" "$DIR/Sources/VictorInsomnia/BuildInfo.swift"
echo "Build timestamp: $BUILD_TIMESTAMP"

# Tests first: several of them pin the order of things in the source (tone
# before release, restore before playback) that nothing else would catch.
# SKIP_TESTS=1 forces a build anyway.
if [ "${SKIP_TESTS:-0}" != "1" ]; then
    echo "Running tests..."
    TESTLOG="$(mktemp -t victor-insomnia-tests)"
    if ! swift test > "$TESTLOG" 2>&1; then
        grep -E "error:|failed \(" "$TESTLOG" | head -20
        echo ""
        echo "❌ Tests failed — NOT deploying (full log: $TESTLOG)."
        echo "   Fix them, or force with: SKIP_TESTS=1 ./build-app.sh"
        exit 1
    fi
    grep -E "Executed [0-9]+ tests" "$TESTLOG" | tail -1
    rm -f "$TESTLOG"
fi

if [ "${UNIVERSAL:-0}" = "1" ]; then
    ARCH_FLAGS=(--arch arm64 --arch x86_64)
else
    ARCH_FLAGS=()
fi
swift build -c "$BUILD_CONFIG" "${ARCH_FLAGS[@]}"
# Asked of SwiftPM, never spelled out: Swift 6.4 moved the output to
# .build/out/Products/Release, and the old hard-coded path kept installing the
# last binary built there (Oct 22) while every build since went unshipped.
BINARY="$(swift build -c "$BUILD_CONFIG" "${ARCH_FLAGS[@]}" --show-bin-path)/VictorInsomnia"

rm -rf "$APP_DIR"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
# The icon: assets/AppIcon.png, drawn by tools/make-icon.swift (own artwork) → ICNS
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for SIZE in 16 32 128 256 512; do
    sips -z $SIZE $SIZE "$DIR/assets/AppIcon.png" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null
    sips -z $((SIZE * 2)) $((SIZE * 2)) "$DIR/assets/AppIcon.png" --out "$ICONSET/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$CONTENTS/Resources/AppIcon.icns"
rm -rf "$(dirname "$ICONSET")"
cp "$BINARY" "$CONTENTS/MacOS/$APP_NAME"
# The synthesized heartbeat + flatline (sounds/CREDITS.md): what InsomniaSounds
# plays when ~/.victor-insomnia/sounds has none of its own.
cp -R "$DIR/sounds" "$CONTENTS/Resources/sounds"
# What the 🛰️ Claude RC row runs when ~/.victor-insomnia/claude-rc.sh is absent.
cp "$DIR/scripts/claude-rc.sh" "$CONTENTS/Resources/claude-rc.sh"

cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

# A stable identity when there is one (export CODESIGN_IDENTITY=…); ad-hoc
# otherwise. This app asks for no privacy grants, so ad-hoc costs nothing.
SIGNING_IDENTITY="${CODESIGN_IDENTITY:-}"
if [ -z "$SIGNING_IDENTITY" ]; then
    for CANDIDATE in "Victor Addons Local Code Signing"; do
        if security find-identity -v -p codesigning "$HOME/Library/Keychains/login.keychain-db" | grep -Fq "$CANDIDATE"; then
            SIGNING_IDENTITY="$CANDIDATE"
            break
        fi
    done
fi
codesign --force --sign "${SIGNING_IDENTITY:--}" "$APP_DIR"

echo "✅ Installed $APP_DIR"
echo "   Restart it with: pkill -f \"$APP_NAME\"; open \"$APP_DIR\""
