#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

readonly ROOT="$PWD"
readonly DERIVED_DATA="$ROOT/build/ReleaseDerivedData"
readonly BUILT_APP="$DERIVED_DATA/Build/Products/Release/Zzzap.app"
readonly DISTRIBUTION_DIRECTORY="$ROOT/build/distribution"
readonly ARCHIVE="$DISTRIBUTION_DIRECTORY/Zzzap.zip"
readonly MODE="${1:-}"

if [[ $# -gt 1 || ( -n "$MODE" && "$MODE" != --release ) ]]; then
  printf 'Usage: %s [--release]\n' "$0" >&2
  exit 2
fi

if [[ "$MODE" == --release ]]; then
  : "${DEVELOPER_ID_APPLICATION:?Set DEVELOPER_ID_APPLICATION to the Developer ID Application certificate fingerprint}"
  : "${NOTARY_KEYCHAIN_PROFILE:?Set NOTARY_KEYCHAIN_PROFILE to a saved notarytool profile}"
  command -v gitleaks >/dev/null || { printf 'Install Gitleaks before packaging a release.\n' >&2; exit 1; }
  if ! security find-identity -v -p codesigning | awk -v id="$DEVELOPER_ID_APPLICATION" '
    $2 == id && /"Developer ID Application: / { found = 1 }
    END { exit !found }
  '; then
    printf 'No valid Developer ID Application identity matches the specified fingerprint.\n' >&2
    exit 1
  fi
fi

./Scripts/xcodebuild.sh \
  -project Zzzap.xcodeproj \
  -scheme "Zzzap" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  ARCHS='arm64 x86_64' \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY=- \
  build

lipo "$BUILT_APP/Contents/MacOS/Zzzap" -verify_arch arm64 x86_64
codesign --verify --deep --strict "$BUILT_APP"
printf '\nBuilt: %s\n' "$BUILT_APP"

if [[ "$MODE" != --release ]]; then
  printf 'Local build only. Use --release to create a Developer ID signed and notarized archive.\n'
  exit 0
fi

stage=$(mktemp -d "$ROOT/build/.distribution.XXXXXXXX")
trap 'find "$stage" -depth -delete' EXIT
readonly RELEASE_APP="$stage/Zzzap.app"
readonly STAGED_ARCHIVE="$stage/Zzzap.zip"

ditto "$BUILT_APP" "$RELEASE_APP"
codesign --force --sign "$DEVELOPER_ID_APPLICATION" --options runtime --timestamp \
  --preserve-metadata=entitlements "$RELEASE_APP"
codesign --verify --deep --strict "$RELEASE_APP"
gitleaks dir --redact=100 "$RELEASE_APP"

ditto -c -k --keepParent "$RELEASE_APP" "$stage/notary-submission.zip"
xcrun notarytool submit "$stage/notary-submission.zip" --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" --wait
xcrun stapler staple "$RELEASE_APP"

ditto -c -k --keepParent "$RELEASE_APP" "$STAGED_ARCHIVE"
ditto -x -k "$STAGED_ARCHIVE" "$stage/check"
readonly EXTRACTED_APP="$stage/check/Zzzap.app"
codesign --verify --deep --strict "$EXTRACTED_APP"
xcrun stapler validate "$EXTRACTED_APP"
syspolicy_check distribution "$EXTRACTED_APP"

mkdir -p "$DISTRIBUTION_DIRECTORY"
mv -f "$STAGED_ARCHIVE" "$ARCHIVE"
printf '\nArchive: %s\n' "$ARCHIVE"
shasum -a 256 "$ARCHIVE"
