#!/bin/zsh
# Builds a Universal Sid64.app (arm64 + x86_64), signed with Developer ID when available.
# ./scripts/make-app.sh --release also notarizes, staples and creates Sid64.app.zip.
# Overrides: VERSION, BUILD, SIGN_ID, NOTARY_PROFILE (default "App Store Connect Profile").
set -e
cd "$(dirname "$0")/.."
VERSION="${VERSION:-0.11.0}"
BUILD="${BUILD:-1100}"
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/Sid64"
APP=build/Sid64.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Sid64"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/TERM.PRG Resources/TERM128.PRG docs/BBS-LIST.md "$APP/Contents/Resources/"
# Keep the bundle identifier so existing preferences and signed updates remain compatible.
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Sid64</string>
    <key>CFBundleDisplayName</key><string>Sid64</string>
    <key>CFBundleIdentifier</key><string>com.c64emu.C64</string>
    <key>CFBundleExecutable</key><string>Sid64</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.11.0</string>
    <key>CFBundleVersion</key><string>1100</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key><string>Commodore 64 Media</string>
            <key>CFBundleTypeRole</key><string>Viewer</string>
            <key>LSHandlerRank</key><string>Alternate</string>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>prg</string><string>p00</string><string>d64</string><string>d71</string>
                <string>d81</string><string>g64</string><string>t64</string><string>tap</string>
                <string>crt</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
PLIST
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$BUILD" "$APP/Contents/Info.plist"
echo "APPL????" > "$APP/Contents/PkgInfo"
SIGN_ID="${SIGN_ID:-$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -1)}"
if [ -n "$SIGN_ID" ] && [ "$SIGN_ID" != "-" ]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$APP"
else
  SIGN_ID="-"
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"
echo "Built $APP (signed: $SIGN_ID)"

if [ "$1" = "--release" ]; then
  [ "$SIGN_ID" != "-" ] || { echo "--release needs a Developer ID Application identity" >&2; exit 1; }
  ZIP=build/Sid64.app.zip
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  xcrun notarytool submit "$ZIP" --keychain-profile "${NOTARY_PROFILE:-App Store Connect Profile}" --wait
  xcrun stapler staple "$APP"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  spctl -a -vv -t exec "$APP"
  echo "Notarized and stapled: $ZIP"
fi
