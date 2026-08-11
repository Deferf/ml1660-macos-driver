#!/bin/bash
# Rebuild rastertoqpdl from upstream SpliX source on macOS.
#   usage: ./build.sh
#
# Clones the pinned upstream commit, applies module.mk.patch, builds, and drops
# the resulting arm64 filter next to this script.
set -euo pipefail

# Pinned so the build is reproducible; bump deliberately, not casually.
UPSTREAM="https://github.com/OpenPrinting/splix"
COMMIT="4854286334346059e7fec6f5f2328a23fa5fa774"

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "==> cloning $UPSTREAM @ ${COMMIT:0:12}"
git clone --quiet "$UPSTREAM" "$WORK/splix"
git -C "$WORK/splix" checkout --quiet "$COMMIT"

echo "==> applying module.mk.patch"
patch -s -d "$WORK/splix" -p0 < "$HERE/module.mk.patch"

echo "==> building"
# JBIG is only used by the color CLP models; the ML-1660 grayscale path uses
# compression algorithm 0x11, which is compiled in unconditionally.
make -C "$WORK/splix" DISABLE_JBIG=1 THREADS=4 >/dev/null

cp "$WORK/splix/optimized/rastertoqpdl" "$HERE/rastertoqpdl"
chmod 755 "$HERE/rastertoqpdl"

echo "==> done: $HERE/rastertoqpdl"
file "$HERE/rastertoqpdl"
