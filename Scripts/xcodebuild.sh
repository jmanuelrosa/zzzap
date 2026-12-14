#!/usr/bin/env bash
set -euo pipefail

# Xcode records its environment in DerivedData, so forward only build inputs.
build_environment=(
  "HOME=$HOME"
  "USER=$USER"
  "TMPDIR=${TMPDIR:-/tmp}"
  "PATH=/usr/bin:/bin:/usr/sbin:/sbin"
)
if [[ -n "${DEVELOPER_DIR:-}" ]]; then
  build_environment+=("DEVELOPER_DIR=$DEVELOPER_DIR")
fi

exec /usr/bin/env -i "${build_environment[@]}" /usr/bin/xcodebuild "$@"
