#!/bin/bash
# Builds "Oh No! Wizards in Space.app" next to this script: release build, the app icon (drawn by the game
# itself with --icon), and a minimal bundle around the binary.
set -e
cd "$(dirname "$0")"
swift build -c release
BIN=.build/release/TheHunt
mkdir -p Icon
"$BIN" --snapshot Icon/AppIcon --icon

SET=$(mktemp -d)/AppIcon.iconset
mkdir -p "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s Icon/AppIcon.png --out "$SET/icon_${s}x${s}.png" >/dev/null
  d=$((s * 2))
  sips -z $d $d Icon/AppIcon.png --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Icon/AppIcon.icns

APP="Oh No! Wizards in Space.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/TheHunt"
cp Icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Oh No! Wizards in Space</string>
  <key>CFBundleDisplayName</key><string>Oh No! Wizards in Space</string>
  <key>CFBundleIdentifier</key><string>local.thehunt.wizardsinspace</string>
  <key>CFBundleExecutable</key><string>TheHunt</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
touch "$APP"
echo "Built $APP"
