#!/bin/sh
# Bare gcc/g++ smoke test: no Makefile, no -I/-L flags -- the staged specs
# file and SDK default paths must make a plain invocation work end to end.
cd /home/root/ewokos/bare || exit 1

gcc -o /rootfs/apps/bare_c test.c
echo BARE_C_RC=$?
/rootfs/apps/bare_c
echo BARE_C_RUN_RC=$?

g++ -o /rootfs/apps/bare_cxx test.cc
echo BARE_CXX_RC=$?
/rootfs/apps/bare_cxx
echo BARE_CXX_RUN_RC=$?