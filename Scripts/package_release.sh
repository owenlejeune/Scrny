#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-}"
OUTPUT_DIR="${2:-$ROOT_DIR/build/release}"
DERIVED_DATA="${DERIVED_DATA:-$ROOT_DIR/build/DerivedDataRelease}"

if [[ -z "$VERSION" ]]; then
  VERSION="$(awk -F' = ' '/MARKETING_VERSION/ { gsub(/;/, "", $2); print $2; exit }' "$ROOT_DIR/Scrny.xcodeproj/project.pbxproj")"
fi
VERSION="${VERSION#v}"

SIGN_IDENTITY="${SIGN_IDENTITY:--}"
APP_NAME="Scrny"
APP_PATH="$DERIVED_DATA/Build/Products/Release/${APP_NAME}.app"
DMG_NAME="${APP_NAME}-${VERSION}-universal.dmg"
ZIP_NAME="${APP_NAME}-${VERSION}-universal.zip"
STAGE_DIR="$OUTPUT_DIR/dmg-stage"

echo "==> Building ${APP_NAME} ${VERSION} (Universal Release)..."
rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"

xcodebuild build \
  -project "$ROOT_DIR/Scrny.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES \
  MARKETING_VERSION="$VERSION"

if [[ ! -d "$APP_PATH" ]]; then
  echo "ERROR: Built app not found at $APP_PATH" >&2
  exit 1
fi

echo "==> Verifying Universal Binary architectures and minimum macOS version..."
ARCH_INFO="$(lipo -info "$APP_PATH/Contents/MacOS/$APP_NAME")"
echo "$ARCH_INFO"
echo "$ARCH_INFO" | grep -q "arm64"
echo "$ARCH_INFO" | grep -q "x86_64"

MIN_OS="$(/usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" "$APP_PATH/Contents/Info.plist")"
echo "LSMinimumSystemVersion: $MIN_OS"
[[ "$MIN_OS" == "15.0" ]]

echo "==> Signing ${APP_NAME}.app (identity: ${SIGN_IDENTITY})..."
if [[ "$SIGN_IDENTITY" == "-" ]]; then
  codesign --force --deep --sign - "$APP_PATH"
else
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP_PATH"
fi
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

echo "==> Creating ${ZIP_NAME}..."
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$OUTPUT_DIR/$ZIP_NAME"

echo "==> Creating ${DMG_NAME}..."
rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"
ditto "$APP_PATH" "$STAGE_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$OUTPUT_DIR/$DMG_NAME"

rm -rf "$STAGE_DIR"

if [[ "$SIGN_IDENTITY" != "-" ]]; then
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$OUTPUT_DIR/$DMG_NAME"
fi

echo "==> Generating SHA256SUMS.txt..."
(
  cd "$OUTPUT_DIR"
  shasum -a 256 "$DMG_NAME" "$ZIP_NAME" > SHA256SUMS.txt
  cat SHA256SUMS.txt
)

echo "==> Packaged release artifacts in $OUTPUT_DIR"
