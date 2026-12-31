#!/bin/sh
# Rebuild kernel + full userland after raising PROC_INFO_MAX_CMD_LEN.
set -e
ROOT=${ewokos:-$(cd "$(dirname "$0")/../.." && pwd)}
cd "$ROOT/porting.qemu/kernel"
make
cd "$ROOT/porting.qemu/system"
make x
echo "OS_REBUILD_DONE"
