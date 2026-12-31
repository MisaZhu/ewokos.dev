#!/bin/sh
# Configure ONE GCC prerequisite library (gmp | mpfr | mpc) as aarch64-none-elf
# static, using the EwokOS cross wrapper.  The components must be configured in
# order (mpfr needs gmp built, mpc needs both), so the Makefile drives this
# script once per component with the matching deps staged between runs.
# Host-side autoconf runs natively; only target tests go through cross-cc.sh.
set -e
ARCH=${ARCH:-aarch64}
HW=${HW:-virt}
HERE=$(cd "$(dirname "$0")" && pwd)
DEV=$(cd "$HERE/.." && pwd)
ROOT=${ewokos:-$(cd "$DEV/.." && pwd)}
PORT=$DEV/port/ewokos
B=$DEV/build/$ARCH
SDK=$ROOT/system/build_$ARCH/$HW
DEPS=$B/deps

COMP=${1:?usage: configure-deps.sh gmp|mpfr|mpc}

export PATH=/opt/homebrew/bin:$PATH
export CC=$PORT/cross-cc.sh
export CFLAGS="-O2 -march=armv8-a -fno-builtin-memcpy -fno-builtin-memmove -fno-builtin-memset -mno-outline-atomics -D__ewokos__=1"
export CXXFLAGS="$CFLAGS"

mkdir -p "$DEPS/include" "$DEPS/lib"

case $COMP in
gmp)
	mkdir -p "$B/gmp"
	cd "$B/gmp"
	"$DEV/gmp/upstream/configure" --build=arm-apple-darwin --host=aarch64-none-elf \
		--prefix="$SDK/rootfs/usr" --disable-shared --enable-static \
		--disable-assembly MPN_PATH="arm64 generic" > configure.log 2>&1
	;;
mpfr)
	mkdir -p "$B/mpfr"
	cd "$B/mpfr"
	"$DEV/mpfr/upstream/configure" --build=arm-apple-darwin --host=aarch64-none-elf \
		--prefix="$SDK/rootfs/usr" --disable-shared --enable-static \
		--with-gmp="$DEPS" > configure.log 2>&1
	;;
mpc)
	mkdir -p "$B/mpc"
	cd "$B/mpc"
	"$DEV/mpc/upstream/configure" --build=arm-apple-darwin --host=aarch64-none-elf \
		--prefix="$SDK/rootfs/usr" --disable-shared --enable-static \
		--with-gmp="$DEPS" --with-mpfr="$DEPS" > configure.log 2>&1
	;;
*)
	echo "usage: configure-deps.sh gmp|mpfr|mpc" >&2
	exit 1
	;;
esac
echo "configured $COMP"