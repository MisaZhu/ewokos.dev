#!/bin/sh
# Re-stage the toolchain/workspace and rebuild the rootfs image.
set -e
ROOT=${ewokos:-$(cd "$(dirname "$0")/../.." && pwd)}
export REAL_CC=/Users/misa/opt/arm-gnu-toolchain-14.2.rel1-darwin-arm64-aarch64-none-elf/bin/aarch64-none-elf-gcc
sh "$(cd "$(dirname "$0")/.." && pwd)/stage-guest.sh"
cd "$ROOT/porting.qemu/system"
export PATH=/opt/homebrew/opt/e2fsprogs/sbin:/opt/homebrew/opt/e2fsprogs/bin:$PATH
make sd
echo "REBUILD_SD_DONE"
