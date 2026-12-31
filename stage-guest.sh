#!/bin/sh
# Stage the EwokOS-native toolchain (gmake, binutils, gcc, g++) plus the
# EwokOS SDK and a small in-guest self-host workspace into the virt rootfs.
#
# Usage: devtools/stage-guest.sh [rootfs-dir]
# Default rootfs-dir: porting.qemu/system/build_aarch64
#
# The tools are installed into /bin (the guest shell's PATH is
# /sbin:/bin:/bin/x), with both plain (gcc, as, ld, ...) and target-prefixed
# (aarch64-none-elf-gcc, ...) names so the guest copy of make.rule works
# unmodified.
set -e

# EwokOS source root: ewokos=/abs/path overrides; default is this submodule's
# parent (devtools/stage-guest.sh -> repo root).  DEV is this devtools checkout
# itself, always derived from the script location.
DEV=$(cd "$(dirname "$0")" && pwd)
ROOT=${ewokos:-$(cd "$DEV/.." && pwd)}
ARCH=${ARCH:-aarch64}
HW=${HW:-virt}
BUILD=$DEV/build/$ARCH
GCCSTAGE=$BUILD/gcc/stage
BINUTILS=$BUILD/binutils
DEST=${1:-$ROOT/porting.qemu/system/build_$ARCH}
SDK=$ROOT/system/build_$ARCH/$HW
REAL_CC=${REAL_CC:-aarch64-none-elf-gcc}
LIBGCC_A=${LIBGCC_A:-$($REAL_CC -print-file-name=libgcc.a)}
if [ ! -f "$LIBGCC_A" ]; then
    echo "stage-guest: libgcc.a not found (got $LIBGCC_A)" >&2
    exit 1
fi
# The staged GCC version dir (e.g. 14.2.0) -- detect instead of hardcoding.
GCC_VER_DIR=$(ls "$GCCSTAGE/usr/libexec/gcc/aarch64-none-elf" | head -1)
if [ -z "$GCC_VER_DIR" ]; then
    echo "stage-guest: no GCC version dir under $GCCSTAGE" >&2
    exit 1
fi
GV=aarch64-none-elf/$GCC_VER_DIR

# The drivers live in /bin, so GCC relocates its prefixes relative to
# /bin: exec_prefix=/bin/../lib/gcc=/lib/gcc and
# libexec_prefix=/bin/../libexec/gcc=/libexec/gcc.  When relocated, GCC
# searches ONLY these relocated prefixes (gcc.cc adds the standard
# /usr/libexec prefix only when !gcc_exec_prefix), so the internal tools,
# headers and libgcc.a MUST live under /libexec/gcc and /lib/gcc to match.
mkdir -p "$DEST/bin" "$DEST/libexec/gcc/$GV" \
    "$DEST/lib/gcc/$GV" \
    "$DEST/rootfs/apps"
# Drop any earlier /usr/libexec,/usr/lib/gcc staging (wrong location for a
# /bin driver) so it neither confuses the search nor wastes image space.
rm -rf "$DEST/usr/libexec/gcc" "$DEST/usr/lib/gcc"

# ---- gcc / g++ drivers ---------------------------------------------------
for f in "$GCCSTAGE"/usr/bin/*; do
    b=$(basename "$f")
    # lto-dump is 34 MB and not needed for ordinary builds.
    [ "$b" = "lto-dump" ] && continue
    cp -p "$f" "$DEST/bin/$b"
done

# ---- gcc internal tools --------------------------------------------------
for f in cc1 cc1plus collect2 lto1 lto-wrapper liblto_plugin.a; do
    cp -p "$GCCSTAGE/usr/libexec/gcc/$GV/$f" \
        "$DEST/libexec/gcc/$GV/$f"
done

# ---- gcc headers + target libgcc -----------------------------------------
rsync -a "$GCCSTAGE/usr/lib/gcc/$GV/include/" \
    "$DEST/lib/gcc/$GV/include/"
rsync -a "$GCCSTAGE/usr/lib/gcc/$GV/include-fixed/" \
    "$DEST/lib/gcc/$GV/include-fixed/"
cp -p "$LIBGCC_A" "$DEST/lib/gcc/$GV/libgcc.a"
cp -p "$LIBGCC_A" "$DEST/lib/libgcc.a"

# ---- EwokOS link specs ----------------------------------------------------
# EwokOS has no crt files: _start lives in libewoksys.a (zeroes bss, runs
# .init_array, calls main), and SDK apps link with ld directly.  A bare `gcc`
# invocation otherwise follows GCC's newlib defaults and dies looking for
# crt0/crti/crtn/crtbegin/crtend.  This specs file (found via the startfile
# prefixes at /lib/gcc/$GV/specs) drops the crt files, links the EWOK library
# group, pins text like the app Makefiles (-Ttext=100, except for -shared/-r),
# and aligns cc1plus with the EWOK_STL build flags (no cxa-atexit/exceptions/
# rtti -- the SDK provides no __cxa_atexit or libstdc++).
cp -p "$DEV/guest/specs" "$DEST/lib/gcc/$GV/specs"

# ---- binutils ------------------------------------------------------------
# Install each tool under its plain and target-prefixed name.
stage_bin() {
    src=$1
    shift
    for name in "$@"; do
        cp -p "$src" "$DEST/bin/$name"
    done
}
stage_bin "$BINUTILS/gas/as-new" as aarch64-none-elf-as
stage_bin "$BINUTILS/ld/ld-new" ld aarch64-none-elf-ld
stage_bin "$BINUTILS/binutils/ar" ar aarch64-none-elf-ar
stage_bin "$BINUTILS/binutils/nm-new" nm aarch64-none-elf-nm
stage_bin "$BINUTILS/binutils/ranlib" ranlib aarch64-none-elf-ranlib
stage_bin "$BINUTILS/binutils/objcopy" objcopy aarch64-none-elf-objcopy
stage_bin "$BINUTILS/binutils/objdump" objdump aarch64-none-elf-objdump
stage_bin "$BINUTILS/binutils/readelf" readelf aarch64-none-elf-readelf
stage_bin "$BINUTILS/binutils/size" size aarch64-none-elf-size
stage_bin "$BINUTILS/binutils/strings" strings aarch64-none-elf-strings
stage_bin "$BINUTILS/binutils/strip-new" strip aarch64-none-elf-strip
stage_bin "$BINUTILS/binutils/addr2line" addr2line aarch64-none-elf-addr2line
stage_bin "$BINUTILS/binutils/cxxfilt" cxxfilt aarch64-none-elf-cxxfilt
stage_bin "$BINUTILS/binutils/elfedit" elfedit aarch64-none-elf-elfedit

# ---- /bin/sh for make ----------------------------------------------------
# GNU make runs any recipe with shell metacharacters (&&, ;, |, ...) via
# execvp("/bin/sh", {"-c", line}).  The rootfs ships bash but no sh, so such
# recipes died with ENOENT (Error 127).  bash is a real POSIX shell (correct
# exit status, keeps the build cwd), unlike the interactive `shell` whose -c
# always returns 0 and chdir's to HOME.  Expose it as /bin/sh when present
# (bash is a sibling project; without it compound recipes still need a sh).
if [ -f "$DEST/bin/bash" ]; then
    cp -p "$DEST/bin/bash" "$DEST/bin/sh"
else
    echo "stage-guest: warning: no $DEST/bin/bash; /bin/sh not staged" >&2
fi

# ---- EwokOS SDK headers and archives -------------------------------------
# Keep /include and /lib in sync with the current SDK (including the EWOK_STL
# fixes), and also expose them at /usr/include so a bare gcc invocation finds
# the C library headers on its default system include path.
rsync -a --exclude '.stl_headers_timestamp' "$SDK/include/" "$DEST/include/"
rsync -a "$SDK/lib/" "$DEST/lib/"
mkdir -p "$DEST/usr/include"
rsync -a --exclude '.stl_headers_timestamp' "$SDK/include/" "$DEST/usr/include/"
# The g++ driver hardcodes -lstdc++ (cp/g++spec.cc, not overridable by specs);
# EWOK_STL + libcxx are the C++ runtime here.  A linker script named
# libstdc++.a satisfies that reference and pulls the real archives in.
printf 'GROUP(-lewokstl -lcxx)\n' > "$DEST/lib/libstdc++.a"
# The SDK headers lean on the cross toolchain's newlib headers for the
# freestanding ones (stdint.h, inttypes.h, ...): GCC's internal stdint.h
# wrapper does #include_next <stdint.h>, which on the host lands in
# $TC/aarch64-none-elf/include.  Mirror that here as the last-resort system
# dir; --ignore-existing keeps the SDK copies authoritative where both exist.
TC_INCLUDE=$(dirname "$LIBGCC_A")/../../../../aarch64-none-elf/include
if [ -d "$TC_INCLUDE" ]; then
    rsync -a --ignore-existing "$TC_INCLUDE/" "$DEST/usr/include/"
else
    echo "stage-guest: newlib include dir not found: $TC_INCLUDE" >&2
    exit 1
fi

# ---- in-guest self-host workspace (optional test scaffolding) ------------
# STAGE_WORKSPACE=0 installs only the toolchain + SDK (the normal
# `make projs devtools` path for arbitrary machines); the default also drops
# the small self-host/clock test workspace used by the virt guest test.
if [ "${STAGE_WORKSPACE:-1}" = "1" ] && [ "$ARCH" = "aarch64" ]; then
GWS=$DEST/home/root/ewokos
mkdir -p "$GWS/projects/apps/clock" "$GWS/system/platform/$ARCH"
cp -p "$ROOT/system/platform/$ARCH/make.rule" \
    "$GWS/system/platform/$ARCH/make.rule"
cp -p "$DEV/guest/make.inc" "$GWS/projects/make.inc"
mkdir -p "$GWS/projects/selfhost"
rsync -a "$DEV/guest/selfhost/" "$GWS/projects/selfhost/"
rsync -a --exclude 'aarch64' --exclude '*.o' --exclude '*.d' \
    --exclude '.hw-current' \
    "$ROOT/projects/apps/clock/" "$GWS/projects/apps/clock/"
cp -p "$DEV/guest/selfhost-test.sh" \
    "$GWS/selfhost-test.sh"
chmod 755 "$GWS/selfhost-test.sh"
mkdir -p "$GWS/bare"
cp -p "$DEV/guest/bare/test.c" \
    "$DEV/guest/bare/test.cc" "$GWS/bare/"
cp -p "$DEV/guest/bare-test.sh" "$GWS/bare-test.sh"
chmod 755 "$GWS/bare-test.sh"
fi
# find -type f is what populates the ext image, so keep a file in /rootfs/apps
# to make sure the directory exists for in-guest app output.
touch "$DEST/rootfs/apps/.keep"

echo "stage-guest: staged into $DEST"
