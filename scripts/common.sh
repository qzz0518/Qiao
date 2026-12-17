#!/usr/bin/env bash
# Shared by the build scripts. Sourced, not run.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Where builds and release artifacts go. On the maintainer's machine they live
# on the external disk; anywhere else, or with the disk unplugged, they fall
# back to .build and dist in the checkout.
if [ -n "${QIAO_BUILD_ROOT:-}" ] && [ -d "$QIAO_BUILD_ROOT" ] && [ -w "$QIAO_BUILD_ROOT" ]; then
  BUILD_ROOT="${QIAO_BUILD_ROOT%/}"
elif [ -d /Volumes/WD4T ] && [ -w /Volumes/WD4T ]; then
  BUILD_ROOT="/Volumes/WD4T/DevCache/qiao"
else
  BUILD_ROOT=""
fi
if [ -n "$BUILD_ROOT" ]; then
  SCRATCH="$BUILD_ROOT/build"
  DIST="$BUILD_ROOT/dist"
else
  SCRATCH="$ROOT/.build"
  DIST="$ROOT/dist"
fi

APP_NAME="Qiao"
SOURCE_INFO="$ROOT/Resources/Info.plist"
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$SOURCE_INFO")"

# What the app was called before it became Qiao. Install and uninstall clean
# these up so an old copy never fights the new one for the hotkey.
LEGACY_LABEL="com.local.doubao-hotkey-bridge"
LEGACY_APP="DoubaoHotkeyBridge.app"

# The Developer ID identity in the login keychain, if there is one.
developer_id() {
  security find-identity -v -p codesigning 2>/dev/null | awk '/Developer ID Application:/ {print $2; exit}'
}
