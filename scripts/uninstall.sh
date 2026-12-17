#!/usr/bin/env bash
# Quits Qiao and removes the app, along with a leftover Doubao Hotkey Bridge
# from before the rename. Settings and logs stay. macOS drops the login item
# once its app is gone.
set -euo pipefail
source "$(dirname "$0")/common.sh"

uid="$(id -u)"
osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
legacy_plist="$HOME/Library/LaunchAgents/$LEGACY_LABEL.plist"
launchctl bootout "gui/$uid" "$legacy_plist" 2>/dev/null || true
rm -f "$legacy_plist"
pkill -x DoubaoHotkeyBridge 2>/dev/null || true
for app in "$APP_NAME.app" "$LEGACY_APP"; do
  rm -rf "/Applications/$app" "$HOME/Applications/$app"
done

echo "uninstalled $APP_NAME"
