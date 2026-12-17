#!/usr/bin/env bash
# Builds the release DMG: Universal 2, Developer ID signed, notarized and
# stapled — the app first, then the image around it.
#   ./scripts/release.sh
# Secrets stay in the login keychain and are referred to only by identity hash
# and notary profile name. NOTARIZE=0 skips Apple, for a dry run.
set -euo pipefail
source "$(dirname "$0")/common.sh"
cd "$ROOT"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$SOURCE_INFO")"
NOTARIZE="${NOTARIZE:-1}"
# One stored `notarytool store-credentials` profile covers everything the
# team signs; this Mac keeps it under the name of the first app that needed it.
NOTARY_PROFILE="${NOTARY_PROFILE:-Charker-Notary}"
APP="$DIST/$APP_NAME.app"
APP_ZIP="$DIST/$APP_NAME-$VERSION.app.zip"
DMG="$DIST/$APP_NAME-$VERSION.dmg"

# The DMG has to match a commit someone can check out.
if [ -n "$(git status --porcelain)" ]; then
  echo "release needs a clean working tree" >&2
  exit 1
fi

IDENTITY="${IDENTITY:-$(developer_id)}"
if [ -z "$IDENTITY" ]; then
  echo "no Developer ID Application identity in the keychain" >&2
  exit 1
fi

mkdir -p "$DIST"

notarize() {
  local artifact="$1" label="$2"
  local result="$DIST/notary-$label.json" log="$DIST/notary-$label-log.json"
  xcrun notarytool submit "$artifact" --keychain-profile "$NOTARY_PROFILE" \
    --wait --output-format json > "$result"
  local id status
  id="$(plutil -extract id raw -o - "$result")"
  status="$(plutil -extract status raw -o - "$result")"
  xcrun notarytool log "$id" --keychain-profile "$NOTARY_PROFILE" > "$log"
  if [ "$status" != "Accepted" ]; then
    echo "notarization of the $label: $status — see $log" >&2
    exit 1
  fi
  echo "notarized the $label ($id)"
}

if [ "$NOTARIZE" = "1" ]; then
  # Fail before building if the profile is missing or expired.
  xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null
fi

IDENTITY="$IDENTITY" DISTRIBUTION=1 ARCHS="arm64 x86_64" "$ROOT/scripts/make-app.sh" "$APP" >/dev/null
echo "built $APP ($(lipo -archs "$APP/Contents/MacOS/Qiao"))"

# The app carries its own ticket before it is sealed in the DMG, so Gatekeeper
# can check it offline after Finder copies it out of the image.
if [ "$NOTARIZE" = "1" ]; then
  rm -f "$APP_ZIP"
  ditto -c -k --keepParent "$APP" "$APP_ZIP"
  notarize "$APP_ZIP" app
  xcrun stapler staple "$APP" >/dev/null
  xcrun stapler validate "$APP" >/dev/null
  rm -f "$APP_ZIP"
fi

"$ROOT/scripts/make-dmg.sh" "$APP" "$DMG" "$VERSION" "$ROOT/Resources/DMG/background.png" >/dev/null
codesign --force --sign "$IDENTITY" --timestamp "$DMG"

if [ "$NOTARIZE" = "1" ]; then
  notarize "$DMG" dmg
  xcrun stapler staple "$DMG" >/dev/null
  xcrun stapler validate "$DMG" >/dev/null
  spctl --assess --type open --context context:primary-signature --verbose=1 "$DMG"
else
  echo "warning: NOTARIZE=0, this DMG is not publishable" >&2
fi

(cd "$DIST" && shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256")
echo "release: $DMG"
echo "commit:  $(git rev-parse --short HEAD)"
