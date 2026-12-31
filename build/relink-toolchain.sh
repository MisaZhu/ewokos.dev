#!/bin/sh
# Relink the native toolchain against the refreshed SDK libc (new exec cap).
# make auto-relinks (its link target depends on the SDK archives); gcc and
# binutils do not list the SDK libs as prerequisites, so drop their final
# linked executables to force a relink (objects are reused, no recompile).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
DEV=$(cd "$HERE/.." && pwd)
ROOT=${ewokos:-$(cd "$DEV/.." && pwd)}
ARCH=${ARCH:-aarch64}
B=$DEV/build/$ARCH

# --- GNU make (auto relink via lib prereqs) ---
make -C "$DEV/make"

# --- binutils: force relink ---
rm -f "$B/binutils/gas/as-new" "$B/binutils/ld/ld-new"
for t in ar nm-new ranlib objcopy objdump readelf size strings strip-new \
         addr2line cxxfilt elfedit; do
    rm -f "$B/binutils/binutils/$t"
done
make -C "$B/binutils" MAKEINFO=true

# --- gcc: force relink of driver + compilers, then reinstall ---
G=$B/gcc/gcc
rm -f "$G/xgcc" "$G/xg++" "$G/cc1" "$G/cc1plus" "$G/collect2" "$G/cpp" \
      "$G/lto1" "$G/lto-wrapper"
make -C "$B/gcc" all-gcc MAKEINFO=true
make -C "$B/gcc" install-gcc MAKEINFO=true DESTDIR="$B/gcc/stage"
echo "RELINK_TOOLCHAIN_DONE"
