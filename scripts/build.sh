#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

cd "$ROOT"
swift build -c release --scratch-path "$SCRATCH"

echo "$SCRATCH/release/Qiao"
