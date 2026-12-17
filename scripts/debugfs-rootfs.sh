#!/bin/sh
set -eu

REAL_DEBUGFS=${ONEOS_REAL_DEBUGFS:-/usr/sbin/debugfs}
ROOT=${ONEOS_IMAGE_ROOT:-}

if [ "$#" -ne 3 ] || [ "$1" != "-R" ] || [ -z "$ROOT" ]; then
    exec "$REAL_DEBUGFS" "$@"
fi

TARGET=$(readlink -f -- "$3" 2>/dev/null || true)
ROOT_CANON=$(readlink -f -- "$ROOT")
if [ "$TARGET" != "$ROOT_CANON" ]; then
    exec "$REAL_DEBUGFS" "$@"
fi

exec python3 -I "$(dirname "$0")/debugfs-rootfs.py" "$2" "$ROOT_CANON"
