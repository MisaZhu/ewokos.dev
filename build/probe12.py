#!/usr/bin/env python3
import select, socket, sys, time
SOCK="/tmp/ewok_ser.sock"; LOG="/tmp/probe12.log"; PROMPT_END=b"\x1b[0m "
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
def expect(substr,to):
    global buf; dl=time.time()+to
    while time.time()<dl:
        if substr in buf: return True
        r,_,_=select.select([s],[],[],0.5)
        if r:
            d=s.recv(65536)
            if not d: return False
            log(d); buf+=d
    return False
# Explicit login handshake: the password prompt also ends with the color
# reset, so the generic prompt matcher must not run until the shell is up.
# Kick with a newline: an already-printed login prompt is not replayed on
# socket connect.
s.sendall(b"\n")
if not expect(b"login:",60): log(b"\n!!! NO LOGIN PROMPT\n"); sys.exit(1)
send("root")
if not expect(b"password:",30): log(b"\n!!! NO PASSWORD PROMPT\n"); sys.exit(1)
send("root")
if not expect_prompt(60): log(b"\n!!! NO SHELL PROMPT\n"); sys.exit(1)
cmds=[
 "sh /home/root/ewokos/bare-test.sh",
 "sh /home/root/ewokos/selfhost-test.sh",
]
for c in cmds: run(c,600)
log(b"\n=== PROBE12 END ===\n"); drain()