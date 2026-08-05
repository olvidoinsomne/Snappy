#!/bin/zsh
set -euo pipefail

# Build Snappy and install to a stable path so Accessibility permission sticks
# across rebuilds. Prefer this over launching from DerivedData.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export DEVELOPER_DIR

DEST_DIR="${HOME}/Applications"
DEST_APP="${DEST_DIR}/Snappy.app"
DERIVED="${ROOT}/build/DerivedData"
PRODUCT="${DERIVED}/Build/Products/Release/Snappy.app"

cd "$ROOT"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen is required. Install with: brew install xcodegen" >&2
  exit 1
fi

xcodegen generate
xcodebuild \
  -scheme Snappy \
  -configuration Release \
  -derivedDataPath "$DERIVED" \
  build

mkdir -p "$DEST_DIR"
rm -rf "$DEST_APP"
cp -R "$PRODUCT" "$DEST_APP"

# Stable ad-hoc signature + identifier helps TCC keep the Accessibility grant
# when replacing the app at the same path.
codesign \
  --force \
  --deep \
  --sign - \
  --identifier "com.snappy.windowmanager" \
  "$DEST_APP"

xattr -cr "$DEST_APP" 2>/dev/null || true

echo ""
echo "Installed: $DEST_APP"
echo "1. Open System Settings → Privacy & Security → Accessibility"
echo "2. Enable Snappy (remove older DerivedData copies if listed)"
echo "3. Launch from ~/Applications/Snappy.app going forward"
echo ""

open "$DEST_APP"
