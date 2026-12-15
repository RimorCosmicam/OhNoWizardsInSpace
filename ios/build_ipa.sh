#!/bin/bash
# Builds an unsigned "Wizards in Space.ipa" for iPhone and iPad (needs Xcode with the iOS SDK).
# Sideload it with AltStore or Sideloadly, which re-sign it with your Apple ID.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build/ios
APP="$OUT/Payload/TheHunt.app"
rm -rf "$OUT"
mkdir -p "$APP"

SDK=$(xcrun --sdk iphoneos --show-sdk-path)
echo "iOS SDK: $SDK"
xcrun -sdk iphoneos swiftc \
  -target arm64-apple-ios17.0 -sdk "$SDK" \
  -module-name TheHunt -swift-version 5 -Ounchecked -wmo \
  $(find Sources/TheHunt -name '*.swift' | sort) \
  -o "$APP/TheHunt"

# icons: iOS wants them square and opaque (it rounds the corners itself)
FLAT="$OUT/AppIcon-flat.png"
sips -s format jpeg ios/AppIcon.png --out "$OUT/AppIcon.jpg" >/dev/null
sips -s format png "$OUT/AppIcon.jpg" --out "$FLAT" >/dev/null
icon() { sips -z "$2" "$2" "$FLAT" --out "$APP/$1" >/dev/null; }
icon AppIcon60x60@2x.png 120
icon AppIcon60x60@3x.png 180
icon AppIcon76x76@2x~ipad.png 152
icon AppIcon83.5x83.5@2x~ipad.png 167

sed "s/BUILD_NUMBER/${GITHUB_RUN_NUMBER:-1}/" ios/Info.plist > "$APP/Info.plist"
plutil -convert binary1 "$APP/Info.plist"
printf 'APPL????' > "$APP/PkgInfo"

# ad-hoc signature so the bundle is well formed; sideloading tools replace it with yours
codesign --force --sign - --timestamp=none "$APP"

(cd "$OUT" && zip -qry "Wizards in Space.ipa" Payload)
ls -la "$OUT/Wizards in Space.ipa"
