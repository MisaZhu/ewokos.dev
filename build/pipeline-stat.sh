#!/bin/sh
set -e
ROOT=${ewokos:-$(cd "$(dirname "$0")/../.." && pwd)}
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/porting.qemu/system"
make x
sh "$HERE/relink-toolchain.sh"
sh "$HERE/rebuild-sd.sh"
echo PIPELINE_DONE
