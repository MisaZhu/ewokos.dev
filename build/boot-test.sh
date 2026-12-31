#!/bin/sh
# Boot the virt guest headless with a serial socket + logfile for scripted tests.
ROOT=${ewokos:-$(cd "$(dirname "$0")/../.." && pwd)}
cd "$ROOT/porting.qemu/kernel" || exit 1
rm -f /tmp/ewok_ser.sock /tmp/ewok_mon.sock /tmp/ewok_serial.log
nohup qemu-system-aarch64 \
  -M virt,highmem=on,gic-version=3,accel=hvf -cpu host -m 8192 -smp 4 \
  -display none \
  -chardev socket,id=ser0,path=/tmp/ewok_ser.sock,server=on,wait=off,logfile=/tmp/ewok_serial.log \
  -serial chardev:ser0 \
  -monitor unix:/tmp/ewok_mon.sock,server=on,wait=off \
  -kernel kernel8.img \
  -drive file=../system/root_aarch64.img,format=raw,id=blk0,if=none \
  -device virtio-blk-device,drive=blk0 \
  -netdev user,id=net0 -device virtio-net-device,netdev=net0 \
  -fsdev local,id=fsdev0,path=$HOME,security_model=none \
  -device virtio-9p-device,fsdev=fsdev0,mount_tag=hostshare \
  > /tmp/qemu_boot.log 2>&1 &
echo "QEMU_PID=$!"
