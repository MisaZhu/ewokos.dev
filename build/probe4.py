import importlib.util, os, sys
spec = importlib.util.spec_from_file_location("sd", os.path.join(os.path.dirname(os.path.abspath(__file__)), "ser-drive.py"))
# reuse helpers by exec-ing only the function defs is messy; instead inline a minimal driver
import re, select, socket, time
s=socket.socket(socket.AF_UNIX,socket.SOCK_STREAM); s.connect("/tmp/ewok_ser.sock")
buf=b""; logf=open("/tmp/probe4.log","wb")
def log(d):
    logf.write(d); logf.flush(); sys.stdout.write(d.decode("utf-8","replace")); sys.stdout.flush()
def recv_until(p,t):
    global buf; dl=time.time()+t
    while time.time()<dl:
        if p in buf: return True
        r,_,_=select.select([s],[],[],0.5)
        if r:
            d=s.recv(65536)
            if not d: return False
            log(d); buf+=d
    return False
def prompt(t):
    global buf; dl=time.time()+t
    while time.time()<dl:
        if buf.endswith(b"\x1b[0m ") and b"]:" in buf[-256:]: return True
        r,_,_=select.select([s],[],[],0.5)
        if r:
            d=s.recv(65536)
            if not d: return False
            log(d); buf+=d
    return False
def run(c,t=60):
    global buf; buf=b""; log((">>> "+c+"\n").encode()); s.sendall(c.encode()+b"\n"); return prompt(t)
s.sendall(b"root\n")
if recv_until(b"password:",8): s.sendall(b"root\n")
prompt(20)
for c,t in [("cd /home/root/ewokos/projects/selfhost",20),
            ("aarch64-none-elf-gcc -B/usr/libexec/gcc/aarch64-none-elf/14.2.0/ -c main.c -o aarch64/main.o",120),
            ("echo RC=$?",20),
            ("echo DONE_RC=$?",20)]:
    if not run(c,t): break
log(b"\n=== END ===\n")
