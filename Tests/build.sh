#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
options=(--swift-sdk swift-6.4.0-RELEASE_wasm --product Integration -c release -j 5)
if [[ -n "${SWIFT_SDKS_PATH:-}" ]]; then options+=(--swift-sdks-path "$SWIFT_SDKS_PATH"); fi
swift build "${options[@]}"
