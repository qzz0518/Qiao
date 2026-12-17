#!/usr/bin/env bash
# Quits Qiao and removes the app. Settings and logs stay; macOS drops the
# login item once its app is gone.
set -euo pipefail
source "$(dirname "$0")/common.sh"

osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
rm -rf "/Applications/$APP_NAME.app" "$HOME/Applications/$APP_NAME.app"

echo "uninstalled $APP_NAME"
