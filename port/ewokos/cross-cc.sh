#!/bin/sh
# EWOKOS_CROSS_CC: invoke the aarch64-none-elf cross compiler (or C++ compiler
# when EWOKOS_CROSS_CXX is set) so that it builds and links EwokOS executables:
# EwokOS SDK headers are searched first (newlib only supplies the headers the
# SDK lacks, such as <stdint.h>), and link steps use the EwokOS crt (_start in
# libewoksys) and static libraries instead of newlib.
#
# Used for autotools cross-configures of gmp/mpfr/mpc/binutils/gcc where the
# "host" is the EwokOS aarch64 target.
set -e

ROOT=${ewokos:-$(cd "$(dirname "$0")/../../.." && pwd)}
ARCH=${ARCH:-aarch64}
HW=${HW:-virt}
SDK=${EWOKOS_SDK:-$ROOT/system/build_$ARCH/$HW}
if [ -n "$EWOKOS_CROSS_CXX" ]; then
    REAL=aarch64-none-elf-c++
    CXX_MODE=1
else
    REAL=aarch64-none-elf-gcc
    CXX_MODE=
fi
# Extra flags supplied by the caller (e.g. a port's own compat includes).
EXTRA=${EWOKOS_CROSS_EXTRA_CFLAGS:-}

PORT_DIR=$(cd "$(dirname "$0")" && pwd)
# EwokOS compatibility headers (e.g. stdio_ext.h) shadow the toolchain's
# newlib-only headers, and ewokos-compat.h supplies missing libc functions as
# static inline wrappers (mktemp, freopen, ...).  Do not preprocess the header
# into assembler sources.
PORT_FLAGS="-I$PORT_DIR/include"
if [ -n "$CXX_MODE" ]; then
    # EwokOS C++ uses EWOK_STL (no libstdc++, no exceptions, no RTTI).
    PORT_FLAGS="$PORT_FLAGS -nostdinc++ -fno-rtti -fno-exceptions -fno-use-cxa-atexit -std=c++14"
fi
link=1
asm=0
for a in "$@"; do
    case "$a" in
        -c|-S|-E|-M|-MM|-fsyntax-only|--version|-v|--help|-print-*|-dumpversion|-dumpmachine)
            link=0 ;;
        *.s|*.S|-xassembler)
            asm=1 ;;
    esac
done
if [ "$asm" = 0 ] && [ -f "$PORT_DIR/ewokos-compat.h" ]; then
    PORT_FLAGS="$PORT_FLAGS -include $PORT_DIR/ewokos-compat.h"
fi
# -v with real inputs still links, but configure only uses -v to print the
# version, so leaving link=0 there is harmless.

if [ "$link" = 0 ]; then
    exec "$REAL" -isystem "$SDK/include" $PORT_FLAGS $EXTRA "$@"
fi

LIBGCC_A=$($REAL -print-file-name=libgcc.a)
COMPAT_A=$ROOT/devtools/build/$ARCH/deps/lib/libewokcompat.a
[ -f "$COMPAT_A" ] || COMPAT_A=
CXX_LIBS=
if [ -n "$CXX_MODE" ]; then
    CXX_LIBS=-lewokstl
fi
exec "$REAL" -isystem "$SDK/include" $PORT_FLAGS $EXTRA \
    -nostdlib -Wl,-Ttext=100 -Wl,--allow-multiple-definition \
    "$@" \
    -L"$SDK/lib" \
    -Wl,--start-group $CXX_LIBS -lewoksys -lc -lgloss -lopenlibm $COMPAT_A -Wl,--end-group \
    "$LIBGCC_A"
