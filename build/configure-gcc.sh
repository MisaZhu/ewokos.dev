#!/bin/sh
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
DEV=$(cd "$HERE/.." && pwd)
ROOT=${ewokos:-$(cd "$DEV/.." && pwd)}
ARCH=${ARCH:-aarch64}
DEPS=$DEV/build/$ARCH/deps
PORT=$DEV/port/ewokos
mkdir -p $DEV/build/$ARCH/gcc
cd $DEV/build/$ARCH/gcc
export PATH=/opt/homebrew/bin:$PATH
export CC=$PORT/cross-cc.sh
export CXX=$PORT/cross-cxx.sh
export CFLAGS="-O2 -march=armv8-a -fno-builtin-memcpy -fno-builtin-memmove -fno-builtin-memset -mno-outline-atomics -D__ewokos__=1"
export CXXFLAGS="$CFLAGS"
export CC_FOR_BUILD=clang
export CXX_FOR_BUILD=clang++
# aarch64 EwokOS is little-endian.  GCC's sub-configure runs AC_C_BIGENDIAN in
# C++ mode, where its magic-array probe (0x89D3... into short int) is a
# narrowing error under the default gnu++17, so the cross fallback always
# reports "unknown endianness".  Preset it via CONFIG_SITE: unlike a
# VAR=VALUE configure argument (which the GCC top level strips from the
# forwarded sub-configure args), the site file is loaded by every configure.
export CONFIG_SITE=$PORT/config.site
export ac_cv_c_bigendian=no
exec $DEV/gcc/upstream/configure \
  --build=arm-apple-darwin --host=aarch64-none-elf --target=aarch64-none-elf \
  --prefix=/usr --disable-bootstrap --disable-multilib --disable-nls \
  --disable-werror --disable-shared --enable-static \
  --enable-languages=c,c++ \
  --with-gmp=$DEPS --with-mpfr=$DEPS --with-mpc=$DEPS \
  --disable-libssp --disable-libquadmath --disable-libgomp \
  --disable-libatomic --disable-libvtv --disable-libsanitizer \
  "$@" > configure.log 2>&1
