#!/usr/bin/env python3
"""Headless, fully automated BayouOS demo.

Boots the ISO in QEMU without a window, waits for the serial console
(auto-logged-in as root), runs the verification commands, takes a
screenshot of the VGA console, and writes everything to demo/:

  demo/logs/auto-demo-serial.log       full boot + command transcript
  demo/screenshots/auto-demo-vga.ppm   (and .png if Pillow is installed)

Usage:  python3 source/tools/auto-demo.py [path/to.iso]
Exit code 0 only if `bayou-info` reported all checks passed.
"""
import glob, os, shutil, socket, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
iso = sys.argv[1] if len(sys.argv) > 1 else max(glob.glob(f"{ROOT}/out/bayouos-*.iso"), key=os.path.getmtime, default=None)
if not iso or not os.path.exists(iso):
    sys.exit("No ISO found; build first or pass a path.")

logs, shots = f"{ROOT}/demo/logs", f"{ROOT}/demo/screenshots"
os.makedirs(logs, exist_ok=True); os.makedirs(shots, exist_ok=True)
tmp = tempfile.mkdtemp()
ser_sock, mon_sock = f"{tmp}/serial.sock", f"{tmp}/mon.sock"

accel = ["-machine", "q35,accel=kvm", "-cpu", "host"] if os.access("/dev/kvm", os.W_OK) else ["-machine", "q35"]
qemu = subprocess.Popen(["qemu-system-x86_64", *accel, "-m", "2048", "-smp", "2",
                         "-cdrom", iso, "-boot", "d", "-nic", "user,model=virtio-net-pci",
                         "-display", "none", "-vga", "std",
                         "-serial", f"unix:{ser_sock},server=on,wait=off",
                         "-monitor", f"unix:{mon_sock},server=on,wait=off"])

def connect(path):
    for _ in range(100):
        try:
            s = socket.socket(socket.AF_UNIX); s.connect(path); return s
        except OSError:
            time.sleep(0.2)
    sys.exit(f"could not connect to {path}")

ser = connect(ser_sock); ser.settimeout(1)
transcript = open(f"{logs}/auto-demo-serial.log", "wb")
buf = b""

def read_for(seconds, until=None):
    global buf
    end = time.time() + seconds
    while time.time() < end:
        try:
            chunk = ser.recv(4096)
        except socket.timeout:
            chunk = b""
        if chunk:
            transcript.write(chunk); transcript.flush(); buf += chunk
            if until and until in buf:
                return True
    return False

def send(cmd):
    ser.sendall(cmd.encode() + b"\r")

print("[auto-demo] booting", iso, "(BIOS menu auto-selects after its timeout)")
deadline = time.time() + 600
ready = False
while time.time() < deadline and not ready:
    read_for(10)
    if b"login" in buf or b"root@" in buf or b"bayouos" in buf:
        send("echo __BAYOU_$((1+1))_READY__")
        ready = read_for(10, b"__BAYOU_2_READY__") or b"__BAYOU_2_READY__" in buf
if not ready:
    qemu.kill(); sys.exit("[auto-demo] timed out waiting for the console")

print("[auto-demo] system up; running demo commands")
cmds = ["clear", "cat /etc/os-release", "uname -a", "fastfetch --pipe",
        "bayou-info; echo __RC=$?__", "cat /var/log/bayouos/boot-report.log",
        "zramctl; swapon --show", "nft list ruleset",
        "sysctl vm.swappiness net.ipv4.tcp_congestion_control kernel.kptr_restrict",
        "systemd-analyze", "echo __BAYOU_$((2+2))_DONE__"]
for c in cmds:
    send(c); read_for(30 if "DONE" in c else 8, b"__BAYOU_4_DONE__" if "DONE" in c else None)

# Screenshot of the VGA console (tty1 with autologin + theme)
mon = connect(mon_sock); mon.settimeout(2)
ppm = f"{shots}/auto-demo-vga.ppm"
mon.sendall(f"screendump {ppm}\n".encode()); time.sleep(2)
try:
    from PIL import Image
    Image.open(ppm).save(ppm[:-4] + ".png"); print("[auto-demo] screenshot", ppm[:-4] + ".png")
except Exception:
    print("[auto-demo] screenshot", ppm, "(install Pillow for PNG)")
mon.sendall(b"quit\n"); qemu.wait(timeout=30)
transcript.close(); shutil.rmtree(tmp, ignore_errors=True)

ok = b"__RC=0__" in buf
print("[auto-demo] transcript:", f"{logs}/auto-demo-serial.log")
print("[auto-demo] RESULT:", "ALL CHECKS PASSED" if ok else "some checks failed - see transcript")
sys.exit(0 if ok else 1)
