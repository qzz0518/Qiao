#!/usr/bin/env bash
# Builds Qiao from source and installs it to /Applications (or ~/Applications),
# replacing an older Qiao or Doubao Hotkey Bridge, then opens it. Qiao adds
# itself to the login items on its first launch.
#
# Signed with the Developer ID in the keychain when there is one: macOS ties
# the Accessibility grant to the signature, and an ad-hoc signature changes
# with every build, so the grant would be lost on each reinstall.
set -euo pipefail
source "$(dirname "$0")/common.sh"
cd "$ROOT"

uid="$(id -u)"
IDENTITY="${IDENTITY:-$(developer_id)}"
built="$(IDENTITY="${IDENTITY:--}" "$ROOT/scripts/make-app.sh" "$DIST/$APP_NAME.app")"

# The old Doubao Hotkey Bridge: stop it and remove it, or it keeps the trigger.
legacy_plist="$HOME/Library/LaunchAgents/$LEGACY_LABEL.plist"
if [ -f "$legacy_plist" ]; then
  launchctl bootout "gui/$uid" "$legacy_plist" 2>/dev/null || true
  rm -f "$legacy_plist"
  echo "removed old LaunchAgent: $LEGACY_LABEL"
fi
pkill -x DoubaoHotkeyBridge 2>/dev/null && echo "stopped Doubao Hotkey Bridge" || true
for legacy_app in "/Applications/$LEGACY_APP" "$HOME/Applications/$LEGACY_APP"; do
  if [ -d "$legacy_app" ]; then
    rm -rf "$legacy_app"
    echo "removed old app: $legacy_app"
  fi
done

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
