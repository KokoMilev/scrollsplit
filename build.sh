#!/bin/zsh
# Builds ScrollSplit.app next to this script.
set -e
cd "$(dirname "$0")"
APP=ScrollSplit.app
rm -rf $APP
mkdir -p $APP/Contents/MacOS
swiftc -O main.swift -o $APP/Contents/MacOS/ScrollSplit
cat > $APP/Contents/Info.plist <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>ScrollSplit</string>
  <key>CFBundleIdentifier</key><string>local.scrollsplit</string>
  <key>CFBundleExecutable</key><string>ScrollSplit</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --sign - $APP
echo "Built $(pwd)/$APP"
