#!/bin/bash
# ./build.sh            crea build/Lume.app
# ./build.sh --install  la copia in /Applications e la apre
# ./build.sh --dmg      crea dist/Lume-<versione>.dmg (serve l'identità locale di Nod)
# Firma con l'identità "Nod Local Signing" (~/.nod-signing, da make-signing-identity.sh di GGuidotz/nod) se c'è,
# altrimenti ad hoc.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-}"
APP=build/Lume.app
VERSION=$(tr -d '[:space:]' < VERSION)
BUILD=$(git rev-list --count HEAD 2>/dev/null || echo 1)
grep -q "^## $VERSION " CHANGELOG.md || { echo "Manca la sezione ## $VERSION in CHANGELOG.md" >&2; exit 1; }
grep -q "^## $VERSION " CHANGELOG.en.md || { echo "Manca la sezione ## $VERSION in CHANGELOG.en.md" >&2; exit 1; }

rm -rf build && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
MC="${TMPDIR:-/tmp}/lume-modulecache"
for ARCH in arm64 x86_64; do
  swiftc -O -swift-version 5 -parse-as-library -module-cache-path "$MC" \
    -target $ARCH-apple-macos14.0 Sources/App/*.swift -o build/Lume-$ARCH
done
lipo -create build/Lume-arm64 build/Lume-x86_64 -output "$APP/Contents/MacOS/Lume"
rm build/Lume-arm64 build/Lume-x86_64
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"
cp -R Localization/*.lproj "$APP/Contents/Resources/"
cp CHANGELOG.md CHANGELOG.en.md "$APP/Contents/Resources/"

# Icona classica da Resources/Icon/AppIcon-1024.png
SET=build/AppIcon.iconset && mkdir -p "$SET"
for S in 16 32 128 256 512; do
  sips -z $S $S Resources/Icon/AppIcon-1024.png --out "$SET/icon_${S}x${S}.png" >/dev/null
  sips -z $((S*2)) $((S*2)) Resources/Icon/AppIcon-1024.png --out "$SET/icon_${S}x${S}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$APP/Contents/Resources/AppIcon.icns" && rm -rf "$SET"

xattr -cr "$APP"
KC="$HOME/.nod-signing/nod-signing.keychain"
if [ -f "$KC" ]; then
  security unlock-keychain -p nod "$KC"
  codesign --force --options runtime --keychain "$KC" --sign "Nod Local Signing" "$APP"
else
  [ "$MODE" = --dmg ] && { echo "Per un DMG serve l'identità locale (make-signing-identity.sh di GGuidotz/nod)" >&2; exit 1; }
  codesign --force --options runtime --sign - "$APP"
  echo "Attenzione: firma ad hoc."
fi
codesign --verify --strict "$APP"
echo "Creata $APP ($VERSION, build $BUILD)"

case "$MODE" in
  --install)
    osascript -e 'quit app "Lume"' 2>/dev/null || true
    sleep 0.5
    rm -rf /Applications/Lume.app
    cp -R "$APP" /Applications/
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/Lume.app
    open /Applications/Lume.app
    echo "Installata in /Applications" ;;
  --dmg)
    mkdir -p dist && STAGE=build/dmg && rm -rf "$STAGE" && mkdir -p "$STAGE"
    cp -R "$APP" "$STAGE/" && ln -s /Applications "$STAGE/Applications"
    DMG="dist/Lume-$VERSION.dmg" && rm -f "$DMG"
    hdiutil create -volname "Lume $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
    echo "Creato $DMG" ;;
esac
