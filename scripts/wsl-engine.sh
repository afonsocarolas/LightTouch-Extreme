#!/bin/bash
# Builds the Linux engine (libqemu-arm.so) inside WSL Ubuntu from Ubuntu's own -dev libraries, for LightTouch
# Extreme's local work, without the LT_INPUTS dependency prefixes build.sh needs. Run as:
#   wsl -d Ubuntu-24.04 -u root -- bash scripts/wsl-engine.sh [--clean]
# The engine checkout is $QEMU_IOS (default /root/qemu-ios); the build tree and output are under /root/lt-build.
set -euo pipefail
QEMU_IOS=${QEMU_IOS:-/root/qemu-ios}
OBJ=/root/lt-build/linux-engine
[ "${1:-}" = --clean ] && rm -rf "$OBJ"
mkdir -p "$OBJ"
if [ ! -f "$OBJ/build.ninja" ]; then
    # build.sh asks pkg-config for static libraries; Ubuntu's shared ones link the same way here.
    (cd "$OBJ" && "$QEMU_IOS/configure" --target-list=arm-softmmu --without-default-features \
        --without-default-devices --with-devices-arm=portable --enable-tcg --enable-pixman --enable-gcrypt \
        --enable-slirp --python=/usr/bin/python3 --disable-docs --disable-tools --disable-werror --disable-pie \
        --audio-drv-list= "--extra-cflags=-fPIC -DQEMU_IOS_PORTABLE_CRYPTO" > configure.out 2>&1) ||
        { tail -25 "$OBJ/configure.out"; exit 1; }
fi
rm -f "$OBJ/qemu-system-arm"
(cd "$OBJ" && ninja -j"$(nproc)" -d keeprsp > ninja.out 2>&1) || { grep -m25 -E "error|Error" "$OBJ/ninja.out"; exit 1; }
python3 "$QEMU_IOS/contrib/portable/make-shared.py" "$OBJ" > "$OBJ/make-shared.out" 2>&1 ||
    { tail -25 "$OBJ/make-shared.out"; exit 1; }
ls -la "$OBJ/libqemu-arm.so"
