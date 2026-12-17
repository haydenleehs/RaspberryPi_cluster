#!/usr/bin/env python3
"""Pi cluster stats on a 128x64 I2C OLED (SH1106 by default, or SSD1306).

Based on stats.py from https://github.com/mklements/OLED_Stats (PixelOperator font and page layout;
drawn with luma.oled), extended to show the whole cluster.
Cycles through three pages:
  1. Cluster summary  - nodes up, Slurm jobs, login load/temp, IP
  2. Compute nodes    - per-node Slurm state, load, temperature
  3. Login node       - the original OLED_Stats view (IP, CPU, mem, disk)
Data is gathered in a background thread so a slow or dead node never
freezes the display.
"""
import os
import signal
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor

import psutil
from luma.core.interface.serial import i2c
from luma.oled.device import sh1106, ssd1306
from PIL import Image, ImageDraw, ImageFont

# ---- settings -------------------------------------------------------------
WIDTH, HEIGHT = 128, 64
I2C_ADDR = 0x3C
PAGE_SECONDS = 5          # time each page stays on screen
POLL_SECONDS = 5          # how often cluster data is refreshed
ROTATE_180 = os.environ.get("OLED_ROTATION", "0") == "2"
# 1.3" modules are SH1106, 0.96" modules are SSD1306 - both sit at 0x3C
DRIVER = os.environ.get("OLED_DRIVER", "sh1106")
NODES = ["picluster-node01", "picluster-node02", "picluster-node03", "picluster-node04"]
HERE = os.path.dirname(os.path.abspath(__file__))
FONT = ImageFont.truetype(os.path.join(HERE, "PixelOperator.ttf"), 16)
SSH_OPTS = ["-o", "BatchMode=yes", "-o", "ConnectTimeout=2",
            "-o", "ControlMaster=auto", "-o", "ControlPath=/tmp/oled-ssh-%h",
            "-o", "ControlPersist=120"]

# ---- data collection ------------------------------------------------------
data = {"nodes": {n: {"state": "?", "load": "-", "temp": None} for n in NODES},
        "running": 0, "pending": 0}
lock = threading.Lock()


def run(cmd, timeout=4):
    try:
        return subprocess.run(cmd, capture_output=True, text=True,
                              timeout=timeout).stdout.strip()
    except Exception:
        return ""


def node_temp(node):
    out = run(["ssh", *SSH_OPTS, node, "cat /sys/class/thermal/thermal_zone0/temp"])
    try:
        return int(out) / 1000
    except ValueError:
        return None


def collect():
    pool = ThreadPoolExecutor(max_workers=len(NODES))
    while True:
        slurm = {}
        for line in run(["sinfo", "-N", "-h", "-o", "%N %T %O"]).splitlines():
            parts = line.split()
            if len(parts) == 3:
                slurm[parts[0]] = (parts[1], parts[2])
        jobs = run(["squeue", "-h", "-o", "%t"]).split()
        temps = dict(zip(NODES, pool.map(node_temp, NODES)))
        with lock:
            for n in NODES:
                state, load = slurm.get(n, ("?", "-"))
                data["nodes"][n] = {"state": state, "load": load, "temp": temps[n]}
            data["running"] = jobs.count("R")
            data["pending"] = jobs.count("PD")
        time.sleep(POLL_SECONDS)


def short_state(state):
    """Slurm state -> 4-char label; trailing * means slurmctld can't reach it."""
    if state.endswith("*"):
        return "DOWN"
    s = state.rstrip("~#$@^-+!%")
    return {"idle": "idle", "allocated": "busy", "mixed": "mix",
            "drained": "drn", "draining": "drn", "down": "DOWN",
            "completing": "comp"}.get(s, s[:4])


def is_up(n):
    return short_state(n["state"]) in ("idle", "busy", "mix", "comp")


def local_ip():
    for name in ("wlan0", "eth0"):
        for a in psutil.net_if_addrs().get(name, []):
            if a.family.name == "AF_INET":
                return a.address
    return "no IP"


def cpu_temp():
    with open("/sys/class/thermal/thermal_zone0/temp") as f:
        return int(f.read()) / 1000

# ---- pages ----------------------------------------------------------------


def page_summary(d):
    with lock:
        nodes = list(data["nodes"].values())
        r, p = data["running"], data["pending"]
    up = sum(is_up(n) for n in nodes)
    reach = sum(n["temp"] is not None for n in nodes)
    d.text((0, 0), "PI CLUSTER", font=FONT, fill=255)
    d.text((80, 0), f"{up}/{len(nodes)} up", font=FONT, fill=255)
    d.line((0, 16, WIDTH, 16), fill=255)
    d.text((0, 17), f"Jobs  R:{r}  PD:{p}", font=FONT, fill=255)
    d.text((0, 32), f"Load {os.getloadavg()[0]:.2f}  {cpu_temp():.1f}C", font=FONT, fill=255)
    d.text((0, 48), f"SSH ok {reach}/{len(nodes)}", font=FONT, fill=255)


def page_nodes(d):
    with lock:
        items = list(data["nodes"].items())
    for i, (name, n) in enumerate(items):
        y = i * 16
        temp = f"{n['temp']:.0f}C" if n["temp"] is not None else "--"
        load = n["load"] if is_up(n) and n["load"] not in ("N/A", "-") else "-"
        d.text((0, y), "n" + name[-2:], font=FONT, fill=255)
        d.text((24, y), short_state(n["state"]), font=FONT, fill=255)
        d.text((60, y), load, font=FONT, fill=255)
        d.text((100, y), temp, font=FONT, fill=255)


def page_login(d):
    mem = psutil.virtual_memory()
    disk = psutil.disk_usage("/")
    d.text((0, 0), "IP: " + local_ip(), font=FONT, fill=255)
    d.text((0, 16), f"CPU: {psutil.cpu_percent():.0f}%", font=FONT, fill=255)
    d.text((80, 16), f"{cpu_temp():.1f}C", font=FONT, fill=255)
    d.text((0, 32), f"Mem: {mem.used/2**30:.1f}/{mem.total/2**30:.1f}GB {mem.percent:.0f}%",
           font=FONT, fill=255)
    d.text((0, 48), f"Disk: {disk.used/2**30:.0f}/{disk.total/2**30:.0f}GB {disk.percent:.0f}%",
           font=FONT, fill=255)


PAGES = [page_summary, page_nodes, page_login]

# ---- main -----------------------------------------------------------------


def main():
    device_cls = sh1106 if DRIVER == "sh1106" else ssd1306
    oled = device_cls(i2c(port=1, address=I2C_ADDR), width=WIDTH, height=HEIGHT,
                      rotate=2 if ROTATE_180 else 0)

    def stop(*_):
        oled.clear()
        sys.exit(0)
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    threading.Thread(target=collect, daemon=True).start()
    psutil.cpu_percent()  # prime the CPU% counter
    image = Image.new("1", (WIDTH, HEIGHT))
    draw = ImageDraw.Draw(image)
    page, page_start = 0, time.monotonic()
    while True:
        if time.monotonic() - page_start >= PAGE_SECONDS:
            page, page_start = (page + 1) % len(PAGES), time.monotonic()
        draw.rectangle((0, 0, WIDTH, HEIGHT), fill=0)
        try:
            PAGES[page](draw)
        except Exception as e:  # never let one bad reading kill the display
            draw.text((0, 0), "err: " + str(e)[:40], font=FONT, fill=255)
        oled.display(image)
        time.sleep(1)


if __name__ == "__main__":
    main()
