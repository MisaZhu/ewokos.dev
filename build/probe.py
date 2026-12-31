#!/usr/bin/env python3
"""Drive the EwokOS serial console socket: login, run commands, capture output."""
import re
import select
import socket
import sys
import time

SOCK = "/tmp/ewok_ser.sock"
LOG = "/tmp/selfhost_session.log"
PROMPT_END = b"\x1b[0m "

logf = open(LOG, "wb")


def log(data):
    logf.write(data)
    logf.flush()
    sys.stdout.write(data.decode("utf-8", "replace"))
    sys.stdout.flush()


s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect(SOCK)
buf = b""


def recv_until(pattern, timeout, is_regex=True):
    global buf
    deadline = time.time() + timeout
    while time.time() < deadline:
        if is_regex:
            m = re.search(pattern, buf)
        else:
            m = pattern in buf
        if m:
            return True
        r, _, _ = select.select([s], [], [], 0.5)
        if r:
            data = s.recv(65536)
            if not data:
                return False
            log(data)
            buf += data
    return False


def drain():
    global buf
    while True:
        r, _, _ = select.select([s], [], [], 0.3)
        if not r:
            break
        data = s.recv(65536)
        if not data:
            break
        log(data)
        buf += data


def send(line):
    global buf
    buf = b""
    s.sendall(line.encode() + b"\n")


def expect_prompt(timeout):
    global buf
    deadline = time.time() + timeout
    while time.time() < deadline:
        if buf.endswith(PROMPT_END) and b"]:" in buf[-256:]:
            return True
        r, _, _ = select.select([s], [], [], 0.5)
        if r:
            data = s.recv(65536)
            if not data:
                return False
            log(data)
            buf += data
    return False


def run(cmd, timeout=60):
    log(("\n>>> " + cmd + "\n").encode())
    send(cmd)
    ok = expect_prompt(timeout)
    if not ok:
        log(b"\n!!! TIMEOUT waiting for prompt after: " + cmd.encode() + b"\n")
        drain()
    return ok


# login: the console is already sitting at "login:" (output predates our
# connection), so just answer it.  If we land in a shell instead, the
# "root" line is a harmless unknown command and we get a prompt.
send("root")
if recv_until(rb"password:", 10):
    send("root")
if not expect_prompt(30):
    # login may have respawned after an empty/failed attempt; retry once
    if recv_until(rb"login:", 20):
        send("root")
        if recv_until(rb"password:", 10):
            send("root")
    if not expect_prompt(30):
        log(b"!!! login failed\n")
        sys.exit(1)

cmds = [
    ("cd /home/root/ewokos/projects/selfhost", 30),
    ("ls", 30),
    ("mkdir -p aarch64", 30),
    ("ls aarch64", 30),
    ("make", 300),
    ("ls aarch64", 30),
    ("_orig = [", 0),
    ("gcc --version", 60),
    ("g++ --version", 60),
    ("make --version", 60),
    ("ld --version", 60),
    ("cd /home/root/ewokos/projects/selfhost", 30),
    ("make", 600),
    ("/rootfs/apps/selfhost/selfhost", 60),
    ("cd /home/root/ewokos/projects/apps/clock", 30),
    ("make", 900),
]
for cmd, to in cmds:
    if not run(cmd, to):
        break

log(b"\n=== SESSION END ===\n")
drain()
