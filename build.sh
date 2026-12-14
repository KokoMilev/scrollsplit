#!/bin/zsh
# Builds ScrollSplit.app next to this script.
set -e
cd "$(dirname "$0")"
APP=ScrollSplit.app
VERSION=1.2
rm -rf $APP
mkdir -p $APP/Contents/MacOS $APP/Contents/Resources
# One binary for Apple silicon and Intel Macs.
BIN=$(mktemp -d)
for arch in arm64 x86_64; do
  swiftc -O -target $arch-apple-macos12.0 main.swift -o $BIN/$arch
done
lipo -create $BIN/arm64 $BIN/x86_64 -output $APP/Contents/MacOS/ScrollSplit

# App icon: icon/icon.png (1024x1024) -> AppIcon.icns
ICONSET=$(mktemp -d)/AppIcon.iconset
mkdir -p $ICONSET
for s in 16 32 128 256 512; do
  sips -z $s $s icon/icon.png --out $ICONSET/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) icon/icon.png --out $ICONSET/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $ICONSET -o $APP/Contents/Resources/AppIcon.icns

cat > $APP/Contents/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>ScrollSplit</string>
  <key>CFBundleIdentifier</key><string>local.scrollsplit</string>
  <key>CFBundleExecutable</key><string>ScrollSplit</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - $APP
echo "Built $(pwd)/$APP"
