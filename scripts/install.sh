#!/usr/bin/env bash
# Builds Qiao from source, installs it to /Applications (or ~/Applications)
# over any copy already there, and opens it. Qiao adds itself to the login
# items on its first launch.
#
# Signed with the Developer ID in the keychain when there is one: macOS ties
# the Accessibility grant to the signature, and an ad-hoc signature changes
# with every build, so the grant would be lost on each reinstall.
set -euo pipefail
source "$(dirname "$0")/common.sh"
cd "$ROOT"

IDENTITY="${IDENTITY:-$(developer_id)}"
built="$(IDENTITY="${IDENTITY:--}" "$ROOT/scripts/make-app.sh" "$DIST/$APP_NAME.app")"

# A running Qiao would keep the old binary and the trigger.
osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x "$APP_NAME" >/dev/null || break; sleep 0.3; done

target="/Applications/$APP_NAME.app"
if ! { rm -rf "$target" 2>/dev/null && ditto "$built" "$target" 2>/dev/null; }; then
  mkdir -p "$HOME/Applications"
  target="$HOME/Applications/$APP_NAME.app"
  rm -rf "$target"
  ditto "$built" "$target"
fi

open "$target"
echo "installed and opened: $target"
