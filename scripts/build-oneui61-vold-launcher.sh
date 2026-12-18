#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUT=${1:?usage: build-oneui61-vold-launcher.sh <output-file>}
GO_BIN=${GO:-go}
command -v "$GO_BIN" >/dev/null 2>&1 || { echo "Go is required to build the Android arm64 vold launcher" >&2; exit 1; }

tmp=$(mktemp "${TMPDIR:-/tmp}/oneos-vold-launcher.XXXXXX")
trap 'rm -f "$tmp"' EXIT
GOOS=android GOARCH=arm64 CGO_ENABLED=0 "$GO_BIN" build \
    -trimpath -buildvcs=false -ldflags='-s -w -buildid=' \
    -o "$tmp" "$ROOT/scripts/oneui61-vold-launcher/main.go"
install -D -m 0755 "$tmp" "$OUT"
echo "Built Android arm64 One UI 6.1 vold launcher: $OUT"
