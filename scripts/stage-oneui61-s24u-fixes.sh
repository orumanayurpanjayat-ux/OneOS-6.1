#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SYSTEM_EXT=${1:?usage: stage-oneui61-s24u-fixes.sh <extracted-system_ext-root> <overlay-output-dir>}
OUT=${2:?usage: stage-oneui61-s24u-fixes.sh <extracted-system_ext-root> <overlay-output-dir>}

# These hashes identify the matching Qualcomm display libraries in the
# owner-supplied S928BXXS4AYB8 AP. Do not substitute another Samsung build.
DISPLAY_HASH=9c4e0e940c7d8405c082de9f4926c591cb79e30504a9fe61e6073145d402002e
CONFIG_HASH=16cedf973b2fcac4a6aa5026589024d1a49f93e7be48baae8c572fa1bc298539

verify_file() {
    local path=$1 expected=$2 actual
    [[ -f "$path" && ! -L "$path" ]] || { echo "Missing regular firmware file: $path" >&2; exit 1; }
    actual=$(sha256sum "$path" | awk '{print $1}')
    [[ "$actual" == "$expected" ]] || {
        echo "Wrong S24 Ultra firmware file: $path (SHA-256 $actual)" >&2
        exit 1
    }
}

verify_file "$SYSTEM_EXT/lib64/libdisplayconfig.system.qti.so" "$DISPLAY_HASH"
verify_file "$SYSTEM_EXT/lib64/vendor.display.config@2.0.so" "$CONFIG_HASH"
mkdir -p "$OUT"
install -m 0644 "$SYSTEM_EXT/lib64/libdisplayconfig.system.qti.so" "$OUT/libdisplayconfig.system.qti.so"
# The package checksum parser accepts portable flat names, so this asset uses
# underscores; guest_prepare restores its exact Android SONAME in system_ext.
install -m 0644 "$SYSTEM_EXT/lib64/vendor.display.config@2.0.so" "$OUT/vendor_display_config_2.0.so"
"$ROOT/scripts/build-oneui61-vold-launcher.sh" "$OUT/oneos_vold_launcher"
(cd "$OUT" && sha256sum libdisplayconfig.system.qti.so vendor_display_config_2.0.so oneos_vold_launcher)
