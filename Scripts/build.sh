#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

readonly ROOT="$PWD"
readonly DERIVED_DATA="$ROOT/build/ReleaseDerivedData"
readonly BUILT_APP="$DERIVED_DATA/Build/Products/Release/Zzzap.app"
readonly DISTRIBUTION_DIRECTORY="$ROOT/build/distribution"
readonly MODE="${1:-}"

usage() {
  printf 'Usage: %s [--adhoc-release 0.MINOR.PATCH | --release]\n' "$0" >&2
  exit 2
}

case "$MODE" in
  --adhoc-release)
    [[ $# -eq 2 && "$2" =~ ^0\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || usage
    readonly VERSION="$2"
    set -- "MARKETING_VERSION=$VERSION"
    ;;
  ''|--release)
    [[ $# -le 1 ]] || usage
    set --
    ;;
  *) usage ;;
esac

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
  "$@" \
  build

architectures=$(lipo -archs "$BUILT_APP/Contents/MacOS/Zzzap")
if [[ " $architectures " != *' arm64 '* || " $architectures " != *' x86_64 '* ]]; then
  printf 'Expected a universal build, found: %s\n' "$architectures" >&2
  exit 1
fi
codesign --verify --deep --strict "$BUILT_APP"
printf '\nBuilt: %s\n' "$BUILT_APP"

if [[ -z "$MODE" ]]; then
  printf 'Local build only. Use --adhoc-release for an unnotarized release or --release for a Developer ID signed and notarized archive.\n'
  exit 0
fi

if [[ "$MODE" == --adhoc-release ]]; then
  actual_version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$BUILT_APP/Contents/Info.plist")
  if [[ "$actual_version" != "$VERSION" ]]; then
    printf 'Expected bundle version %s, found %s.\n' "$VERSION" "$actual_version" >&2
    exit 1
  fi
  readonly ARCHIVE_NAME="Zzzap-$VERSION.zip"
  readonly IMAGE_NAME="Zzzap-$VERSION.dmg"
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
  readonly IMAGE_ROOT="$stage/image"
  mkdir "$IMAGE_ROOT"
  ditto "$STAGED_APP" "$IMAGE_ROOT/Zzzap.app"
  ln -s /Applications "$IMAGE_ROOT/Applications"
  # Use a copy-backed image to avoid FinderInfo added by the hybrid builder.
  hdiutil create -srcfolder "$IMAGE_ROOT" -fs APFS -format UDZO -volname "Zzzap $VERSION" "$stage/$IMAGE_NAME"
  hdiutil verify "$stage/$IMAGE_NAME"
  (cd "$stage" && shasum -a 256 "$ARCHIVE_NAME" "$IMAGE_NAME" > SHA256SUMS.txt)
fi

mkdir -p "$DISTRIBUTION_DIRECTORY"
if [[ "$MODE" == --adhoc-release ]]; then
  mv -f "$STAGED_ARCHIVE" "$stage/$IMAGE_NAME" "$stage/SHA256SUMS.txt" "$DISTRIBUTION_DIRECTORY/"
  printf '\nRelease files (ad-hoc signed, unnotarized): %s\n' "$DISTRIBUTION_DIRECTORY"
else
  mv -f "$STAGED_ARCHIVE" "$ARCHIVE"
  printf '\nArchive: %s\n' "$ARCHIVE"
  shasum -a 256 "$ARCHIVE"
fi
