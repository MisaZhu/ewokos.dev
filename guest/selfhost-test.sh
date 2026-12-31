#!/bin/sh
echo "=== SELFHOST TOOLS ==="
gcc --version
g++ --version
make --version
ld --version

echo "=== SELFHOST BUILD ==="
cd /home/root/ewokos/projects/selfhost
make clean
make
echo "SELFHOST_MAKE_RC=$?"
/rootfs/apps/selfhost/selfhost
echo "SELFHOST_RUN_RC=$?"

echo "=== CLOCK BUILD ==="
cd /home/root/ewokos/projects/apps/clock
make clean
make
echo "CLOCK_MAKE_RC=$?"

echo "=== SELFHOST DONE ==="
