#!/usr/bin/env bash
# Runs the bare executable, without an app bundle: no icon, and macOS asks for
# Accessibility for the terminal rather than for the app. For the real thing,
# use make-app.sh and open the bundle.
set -euo pipefail
source "$(dirname "$0")/common.sh"

cd "$ROOT"
swift run -c release --scratch-path "$SCRATCH" Qiao "$@"
