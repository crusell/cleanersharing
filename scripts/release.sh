#!/bin/zsh
# Builds a Developer ID signed, notarized CleanerSharing.dmg + CleanerSharing.zip in build/release/.
# Usage: scripts/release.sh [--no-notarize]
# One-time setup: Developer ID Application certificate in the login keychain, and
#   xcrun notarytool store-credentials cshot-notary --apple-id <id> --team-id W6GD3S4634
set -euo pipefail
cd "$(dirname "$0")/.."

TEAM=W6GD3S4634
PROFILE=cshot-notary
OUT=build/release
APP=$OUT/CleanerSharing.app
ID="Developer ID Application: Cristoffer Crusell ($TEAM)"
notarize=${1:-}

rm -rf $OUT && mkdir -p $OUT
BUNDLE_APP=$APP CODESIGN_IDENTITY=$ID BUILD_FLAGS="--arch arm64 --arch x86_64" SIGN_FLAGS="-o runtime --timestamp" scripts/bundle.sh

codesign -d --entitlements - $APP 2>/dev/null | grep -q get-task-allow && { echo "get-task-allow present"; exit 1; }
version=$(defaults read "$PWD/$APP/Contents/Info.plist" CFBundleShortVersionString)

submit() { xcrun notarytool submit "$1" --keychain-profile $PROFILE --wait; }

if [[ $notarize != --no-notarize ]]; then
  ditto -c -k --keepParent $APP $OUT/upload.zip
  submit $OUT/upload.zip
  rm $OUT/upload.zip
  xcrun stapler staple $APP
fi

# Zip of the stapled app, and a DMG with an Applications shortcut.
ditto -c -k --keepParent $APP "$OUT/CleanerSharing-$version.zip"
stage=$(mktemp -d)
ditto $APP $stage/CleanerSharing.app
ln -s /Applications $stage/Applications
hdiutil create -quiet -volname CleanerSharing -srcfolder $stage -format UDZO "$OUT/CleanerSharing-$version.dmg"
rm -rf $stage
codesign --sign "$ID" --timestamp "$OUT/CleanerSharing-$version.dmg"

if [[ $notarize != --no-notarize ]]; then
  submit "$OUT/CleanerSharing-$version.dmg"
  xcrun stapler staple "$OUT/CleanerSharing-$version.dmg"
  spctl -a -vv -t install "$OUT/CleanerSharing-$version.dmg"
fi
# Sparkle feed: one item pointing at this release's zip, signed with the EdDSA key in the login keychain
# (account "cleanersharing", made with generate_keys). Uploaded as a release asset; SUFeedURL points at the latest one.
feed=$(mktemp -d)
cp "$OUT/CleanerSharing-$version.zip" $feed/
.build/artifacts/sparkle/Sparkle/bin/generate_appcast --account cleanersharing \
  --download-url-prefix "https://github.com/crusell/cleanersharing/releases/download/v$version/" \
  --full-release-notes-url "https://github.com/crusell/cleanersharing/releases/tag/v$version" \
  --link https://github.com/crusell/cleanersharing -o $OUT/appcast.xml $feed
rm -rf $feed

# Stable names for the "latest" link: github.com/crusell/cleanersharing/releases/latest/download/CleanerSharing.dmg
cp "$OUT/CleanerSharing-$version.dmg" $OUT/CleanerSharing.dmg
cp "$OUT/CleanerSharing-$version.zip" $OUT/CleanerSharing.zip
ls -lh $OUT
