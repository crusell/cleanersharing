#!/bin/sh
# Builds build/CleanerSharing.app. Signed with a real identity, because ad-hoc signing
# makes macOS forget the Screen Recording permission on every rebuild.
set -eu
cd "$(dirname "$0")/.."
IDENTITY="${CODESIGN_IDENTITY:-Apple Development}"
APP=build/CleanerSharing.app
swift build -c release
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp scripts/Info.plist "$APP/Contents/Info.plist"
cp design/icon/AppIcon.icns "$APP/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/CleanerSharing" "$APP/Contents/MacOS/"
codesign --force --sign "$IDENTITY" "$APP"
echo "Built $APP"
