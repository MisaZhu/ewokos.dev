#!/bin/sh
# Cross-configure GNU binutils for the EwokOS aarch64 target.  The recorded
# invocation (build/aarch64/binutils/config.log) is reproduced here so the
# top-level Makefile can regenerate the build tree from scratch.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
DEV=$(cd "$HERE/.." && pwd)
ROOT=${ewokos:-$(cd "$DEV/.." && pwd)}
ARCH=${ARCH:-aarch64}
PORT=$DEV/port/ewokos
OUT=$DEV/build/$ARCH/binutils
mkdir -p "$OUT"
cd "$OUT"
export PATH=/opt/homebrew/bin:$PATH
export CC=$PORT/cross-cc.sh
export CFLAGS="-O2 -march=armv8-a -fno-builtin-memcpy -fno-builtin-memmove -fno-builtin-memset -mno-outline-atomics -D__ewokos__=1"
exec "$DEV/binutils/upstream/configure" \
  --build=arm-apple-darwin --host=aarch64-none-elf --target=aarch64-none-elf \
  --disable-nls --disable-werror --disable-gprof --disable-gprofng \
  --disable-gold --disable-sim --disable-shared --enable-static \
  --without-zstd --without-debuginfod \
  "$@" > configure.log 2>&1