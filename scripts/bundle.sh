#!/bin/sh
# Builds build/RegionShare.app. Signed with a real identity, because ad-hoc signing
# makes macOS forget the Screen Recording permission on every rebuild.
set -eu
cd "$(dirname "$0")/.."
IDENTITY="${CODESIGN_IDENTITY:-Apple Development}"
APP=build/RegionShare.app
swift build -c release
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp scripts/Info.plist "$APP/Contents/Info.plist"
cp "$(swift build -c release --show-bin-path)/RegionShare" "$APP/Contents/MacOS/"
codesign --force --sign "$IDENTITY" "$APP"
echo "Built $APP"
