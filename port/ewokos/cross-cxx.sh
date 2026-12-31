#!/bin/sh
# C++ variant of cross-cc.sh.  -nostdinc++ keeps the toolchain's libstdc++
# out of scope; callers pass their own -I/-isystem for the C++ headers they
# want (for build-time EwokOS host tools that is EWOK_STL staged in the SDK).
set -e
EWOKOS_CROSS_CXX=1 exec "$(dirname "$0")/cross-cc.sh" "$@"
