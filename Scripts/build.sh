#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

readonly ROOT="$PWD"
readonly DERIVED_DATA="$ROOT/build/ReleaseDerivedData"
readonly BUILT_APP="$DERIVED_DATA/Build/Products/Release/Zzzap.app"
readonly DISTRIBUTION_DIRECTORY="$ROOT/build/distribution"
readonly MODE="${1:-}"

if [[ $# -gt 1 || ( -n "$MODE" && "$MODE" != --beta && "$MODE" != --release ) ]]; then
  printf 'Usage: %s [--beta | --release]\n' "$0" >&2
  exit 2
fi

if [[ -n "$MODE" ]] && ! command -v gitleaks >/dev/null; then
  printf 'Install Gitleaks before packaging with %s.\n' "$MODE" >&2
  exit 1
fi

if [[ "$MODE" == --release ]]; then
  : "${DEVELOPER_ID_APPLICATION:?Set DEVELOPER_ID_APPLICATION to the Developer ID Application certificate fingerprint}"
  : "${NOTARY_KEYCHAIN_PROFILE:?Set NOTARY_KEYCHAIN_PROFILE to a saved notarytool profile}"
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

architectures=$(lipo -archs "$BUILT_APP/Contents/MacOS/Zzzap")
if [[ " $architectures " != *' arm64 '* || " $architectures " != *' x86_64 '* ]]; then
  printf 'Expected a universal build, found: %s\n' "$architectures" >&2
  exit 1
fi
codesign --verify --deep --strict "$BUILT_APP"
printf '\nBuilt: %s\n' "$BUILT_APP"

if [[ -z "$MODE" ]]; then
  printf 'Local build only. Use --beta for an unnotarized archive or --release for a Developer ID signed and notarized archive.\n'
  exit 0
fi

if [[ "$MODE" == --beta ]]; then
  readonly ARCHIVE_NAME=Zzzap-beta.zip
else
  readonly ARCHIVE_NAME=Zzzap.zip
fi
readonly ARCHIVE="$DISTRIBUTION_DIRECTORY/$ARCHIVE_NAME"

stage=$(mktemp -d "$ROOT/build/.distribution.XXXXXXXX")
trap 'find "$stage" -depth -delete' EXIT
readonly STAGED_APP="$stage/Zzzap.app"
readonly STAGED_ARCHIVE="$stage/$ARCHIVE_NAME"

ditto "$BUILT_APP" "$STAGED_APP"
if [[ "$MODE" == --release ]]; then
  codesign --force --sign "$DEVELOPER_ID_APPLICATION" --options runtime --timestamp \
    --preserve-metadata=entitlements "$STAGED_APP"
fi
codesign --verify --deep --strict "$STAGED_APP"
gitleaks dir --redact=100 "$STAGED_APP"

if [[ "$MODE" == --release ]]; then
  ditto -c -k --keepParent "$STAGED_APP" "$stage/notary-submission.zip"
  xcrun notarytool submit "$stage/notary-submission.zip" --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" --wait
  xcrun stapler staple "$STAGED_APP"
fi

ditto -c -k --keepParent "$STAGED_APP" "$STAGED_ARCHIVE"
ditto -x -k "$STAGED_ARCHIVE" "$stage/check"
readonly EXTRACTED_APP="$stage/check/Zzzap.app"
codesign --verify --deep --strict "$EXTRACTED_APP"
if [[ "$MODE" == --release ]]; then
  xcrun stapler validate "$EXTRACTED_APP"
  syspolicy_check distribution "$EXTRACTED_APP"
else
  (cd "$stage" && shasum -a 256 "$ARCHIVE_NAME" > "$ARCHIVE_NAME.sha256")
fi

mkdir -p "$DISTRIBUTION_DIRECTORY"
if [[ "$MODE" == --beta ]]; then
  mv -f "$STAGED_ARCHIVE" "$STAGED_ARCHIVE.sha256" "$DISTRIBUTION_DIRECTORY/"
  printf '\nBeta archive (ad-hoc signed, unnotarized): %s\nChecksum: %s\n' "$ARCHIVE" "$ARCHIVE.sha256"
else
  mv -f "$STAGED_ARCHIVE" "$ARCHIVE"
  printf '\nArchive: %s\n' "$ARCHIVE"
  shasum -a 256 "$ARCHIVE"
fi
