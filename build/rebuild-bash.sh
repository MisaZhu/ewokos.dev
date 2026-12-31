#!/bin/sh
set -e
ROOT=${ewokos:-$(cd "$(dirname "$0")/../.." && pwd)}
export PATH=/opt/homebrew/bin:$PATH
cd $ROOT/projects/bash
make clean
make
echo BASH_BUILD_DONE
