#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

readonly ROOT="$PWD"
readonly DERIVED_DATA="$ROOT/build/ReleaseDerivedData"
readonly BUILT_APP="$DERIVED_DATA/Build/Products/Release/Zzzap.app"
readonly RELEASE_DIRECTORY="$ROOT/build/release"
readonly RELEASE_APP="$RELEASE_DIRECTORY/Zzzap.app"
readonly ARCHIVE="$ROOT/build/Zzzap.zip"

xcodebuild \
  -project Zzzap.xcodeproj \
  -scheme "Zzzap" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  ARCHS='arm64 x86_64' \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY=- \
  build

if [[ "$RELEASE_DIRECTORY" != "$ROOT/build/release" ]]; then
  printf 'Refusing unsafe release directory: %s\n' "$RELEASE_DIRECTORY" >&2
  exit 1
fi

if [[ -d "$RELEASE_DIRECTORY" ]]; then
  find "$RELEASE_DIRECTORY" -depth -delete
fi
mkdir -p "$RELEASE_DIRECTORY"
ditto "$BUILT_APP" "$RELEASE_APP"
codesign --force --sign - "$RELEASE_APP"

if [[ "$ARCHIVE" != "$ROOT/build/Zzzap.zip" ]]; then
  printf 'Refusing unsafe archive path: %s\n' "$ARCHIVE" >&2
  exit 1
fi
rm -f "$ARCHIVE"
ditto -c -k --norsrc --noextattr --noqtn --noacl --keepParent "$RELEASE_APP" "$ARCHIVE"

lipo -archs "$RELEASE_APP/Contents/MacOS/Zzzap"
codesign --verify --deep --strict --verbose=4 "$RELEASE_APP"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$RELEASE_APP/Contents/Info.plist"

printf '\nBuilt: %s\n' "$RELEASE_APP"
printf 'Archive: %s\n' "$ARCHIVE"
shasum -a 256 "$ARCHIVE"
