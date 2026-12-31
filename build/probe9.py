#!/usr/bin/env python3
import re, select, socket, sys, time
SOCK="/tmp/ewok_ser.sock"; LOG="/tmp/probe9.log"; PROMPT_END=b"\x1b[0m "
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
# login if needed
r,_,_=select.select([s],[],[],3)
if r:
    d=s.recv(65536); log(d); buf+=d
if b"password:" in buf:
    send("root")
expect_prompt(30)
cmds=[
 "ls -l /bin/aarch64-none-elf-ld /bin/ld",
 "aarch64-none-elf-ld --version",
 "cd /home/root/ewokos/projects/selfhost",
 "mkdir -p ./ && aarch64-none-elf-ld --version",
 "aarch64-none-elf-ld -Ttext=100 aarch64/main.o aarch64/stl.o -o /rootfs/apps/selfhost/selfhost -L /lib -lwidget++ -lx++ -lx -ltinyjson -lclipboard -lewokstl --start-group -lewoksys -lc -lgloss -lopenlibm --end-group -lcxx",
 "echo LINK_RC=$?",
 "ls -l /rootfs/apps/selfhost/selfhost",
]
for c in cmds: run(c,120)
log(b"\n=== PROBE9 END ===\n"); drain()