#!/usr/bin/env python3
import select, socket, sys, time
SOCK="/tmp/ewok_ser.sock"; LOG="/tmp/probe11.log"; PROMPT_END=b"\x1b[0m "
logf=open(LOG,"wb")
def log(d):
    logf.write(d); logf.flush(); sys.stdout.write(d.decode("utf-8","replace")); sys.stdout.flush()
s=socket.socket(socket.AF_UNIX,socket.SOCK_STREAM); s.connect(SOCK); buf=b""
def drain():
    global buf
    while True:
        r,_,_=select.select([s],[],[],0.3)
        if not r: break
        d=s.recv(65536)
        if not d: break
        log(d); buf+=d
def send(l):
    global buf; buf=b""; s.sendall(l.encode()+b"\n")
def expect_prompt(to):
    global buf; dl=time.time()+to
    while time.time()<dl:
        if buf.endswith(PROMPT_END) and b"]:" in buf[-256:]: return True
        r,_,_=select.select([s],[],[],0.5)
        if r:
            d=s.recv(65536)
            if not d: return False
            log(d); buf+=d
    return False
def run(c,to=60):
    log(("\n>>> "+c+"\n").encode()); send(c)
    if not expect_prompt(to): log(b"\n!!! TIMEOUT\n"); drain()
send("root")
r,_,_=select.select([s],[],[],3)
if r:
    d=s.recv(65536); log(d); buf+=d
if b"password:" in buf: send("root")
expect_prompt(30)
cmds=[
 "sh /home/root/ewokos/selfhost-test.sh",
 "ls -l /rootfs/apps/selfhost/selfhost /rootfs/apps/clock/clock",
 "readelf -h /rootfs/apps/clock/clock",
]
for c in cmds: run(c,600)
log(b"\n=== PROBE11 END ===\n"); drain()