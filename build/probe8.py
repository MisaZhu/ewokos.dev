import sys, select, socket, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect("/tmp/ewok_ser.sock")
buf = b""
logf = open("/tmp/probe8.log", "wb")


def log(d):
    logf.write(d); logf.flush()
    sys.stdout.write(d.decode("utf-8", "replace")); sys.stdout.flush()


def recv_until(p, t):
    global buf
    dl = time.time() + t
    while time.time() < dl:
        if p in buf:
            return True
        r, _, _ = select.select([s], [], [], 0.5)
        if r:
            d = s.recv(65536)
            if not d:
                return False
            log(d); buf += d
    return False


def prompt(t):
    global buf
    dl = time.time() + t
    while time.time() < dl:
        if buf.endswith(b"\x1b[0m ") and b"]:" in buf[-256:]:
            return True
        r, _, _ = select.select([s], [], [], 0.5)
        if r:
            d = s.recv(65536)
            if not d:
                return False
            log(d); buf += d
    return False


def run(c, t=60):
    global buf
    buf = b""
    log((">>> " + c + "\n").encode())
    s.sendall(c.encode() + b"\n")
    return prompt(t)


s.sendall(b"root\n")
if recv_until(b"password:", 8):
    s.sendall(b"root\n")
prompt(20)
G = "/lib/gcc/aarch64-none-elf/14.2.0/include"
for c, t in [
    ("cd /home/root/ewokos/projects/selfhost", 20),
    ('printf "#include <stdarg.h>\\n" > /home/root/t.c', 20),
    ("aarch64-none-elf-gcc -E -nostdinc -I" + G + " /home/root/t.c", 60),
    ("aarch64-none-elf-gcc -E -nostdinc -I/include -I" + G + " main.c", 60),
    ("echo END", 20),
]:
    if not run(c, t):
        break
log(b"\n=== END ===\n")
