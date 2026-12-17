#!/usr/bin/env bash
# Assembles and signs Qiao.app from the SwiftPM product.
#   ./scripts/make-app.sh [output.app]
#
# By default: the host architecture, signed ad-hoc. Environment:
#   IDENTITY=<hash>   sign with this identity (see `developer_id` in common.sh)
#   DISTRIBUTION=1    also the hardened runtime and a secure timestamp, as
#                     notarization requires
#   ARCHS="arm64 x86_64"  a Universal 2 binary
set -euo pipefail
source "$(dirname "$0")/common.sh"
cd "$ROOT"

APP="${1:-$DIST/$APP_NAME.app}"
IDENTITY="${IDENTITY:--}"
DISTRIBUTION="${DISTRIBUTION:-0}"
ARCHS="${ARCHS:-$(uname -m)}"

if [ "$DISTRIBUTION" = "1" ] && [ "$IDENTITY" = "-" ]; then
  echo "DISTRIBUTION=1 needs a Developer ID Application identity" >&2
  exit 1
fi

MIN_MACOS="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$SOURCE_INFO")"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
# The current clang hands the linker the deployment target as the SDK version,
# so the binary claims to be built against macOS 14 and AppKit runs it in that
# system's compatibility mode. Name the real SDK; ld takes the last one given.
# The same fix as Koban's and Dukou's.
LINK_SDK_FLAGS=(
  -Xlinker -platform_version -Xlinker macos
  -Xlinker "$MIN_MACOS" -Xlinker "$SDK_VERSION"
)

read -r -a ARCH_LIST <<< "$ARCHS"
BINARIES=()
for ARCH in "${ARCH_LIST[@]}"; do
  case "$ARCH" in
    arm64|x86_64) ;;
    *) echo "unsupported architecture: $ARCH" >&2; exit 1 ;;
  esac
  ARCH_SCRATCH="$SCRATCH/bundle-$ARCH"
  swift build -c release --triple "$ARCH-apple-macosx" --scratch-path "$ARCH_SCRATCH" \
    --product Qiao "${LINK_SDK_FLAGS[@]}" >/dev/null
  BIN="$(swift build -c release --triple "$ARCH-apple-macosx" --scratch-path "$ARCH_SCRATCH" --show-bin-path)/Qiao"
  # A wrong SDK stamp builds, signs and notarizes without complaint.
  LINKED_SDK="$(otool -l "$BIN" | awk '/LC_BUILD_VERSION/ { found = 1 } found && $1 == "sdk" { print $2; exit }')"
  if [ "$LINKED_SDK" != "$SDK_VERSION" ]; then
    echo "Qiao for $ARCH is stamped with SDK ${LINKED_SDK:-none}, not $SDK_VERSION" >&2
    exit 1
  fi
  BINARIES+=("$BIN")
done

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
if [ "${#BINARIES[@]}" -eq 1 ]; then
  cp "${BINARIES[0]}" "$APP/Contents/MacOS/Qiao"
else
  lipo -create "${BINARIES[@]}" -output "$APP/Contents/MacOS/Qiao"
fi
cp "$SOURCE_INFO" "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

# The debug map lists every source file by absolute path; nothing reads it at
# runtime, and a shipped binary must not carry the builder's home directory.
xcrun strip -S "$APP/Contents/MacOS/Qiao"
PATH_HITS="$(strings - "$APP/Contents/MacOS/Qiao" | grep -F -e "$ROOT" -e "$HOME" || true)"
if [ -n "$PATH_HITS" ]; then
  echo "the binary contains an absolute checkout or home path" >&2
  exit 1
fi

SIGN_FLAGS=(--force --sign "$IDENTITY")
if [ "$DISTRIBUTION" = "1" ]; then
  SIGN_FLAGS+=(--options runtime --timestamp)
fi
codesign "${SIGN_FLAGS[@]}" "$APP"
codesign --verify --strict --verbose=1 "$APP" 2>/dev/null

echo "$APP"
