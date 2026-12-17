# Raspberry Pi HPC Demo Cluster Build Guide - Part 5 (OLED cluster display)

A small OLED screen on the **login node** that shows the whole cluster at a
glance: how many nodes are up, the SLURM queue, and each compute node's state,
load and temperature. It is based on
[mklements/OLED_Stats](https://github.com/mklements/OLED_Stats), extended from
a single-Pi stats screen to a cluster view.

Everything in this part runs on `picluster-login`.

---

## Stage 10: OLED cluster status display

### 1. Wire the display to the login node

This build uses a **1.3" 128×64 I2C OLED** (4 pins: GND, VCC, SCL, SDA).

| OLED pin | Pi header pin | Function       |
|----------|---------------|----------------|
| GND      | 6             | Ground         |
| VCC      | 1             | 3.3V           |
| SCL      | 5             | GPIO3 / SCL    |
| SDA      | 3             | GPIO2 / SDA    |

> ⚠️ **1.3" vs 0.96" screens use different chips.** 1.3" modules are almost
> always **SH1106**; 0.96" modules are **SSD1306**. Both sit at I2C address
> `0x3C`, so `i2cdetect` can't tell them apart. The script defaults to SH1106.
> If you use a 0.96" screen, see step 5.

### 2. Enable I2C and install the tools

Enable I2C (persists across reboots) and load it now without rebooting:

```bash
sudo raspi-config nonint do_i2c 0
```
```bash
sudo dtparam i2c_arm=on && sudo modprobe i2c-dev
```

Install the I2C tools and the Python packages from Debian:

```bash
sudo apt install -y i2c-tools python3-venv python3-pil python3-psutil python3-smbus2
```

Check the display is seen. You should see `3c` in the table:

```bash
sudo i2cdetect -y 1
```

### 3. Copy the program and create its Python environment

> 📁 **The OLED files are in this repo at [`demo_setup/oled_cluster`](oled_cluster):**
> [`cluster_stats.py`](oled_cluster/cluster_stats.py),
> [`oled-cluster.service`](oled_cluster/oled-cluster.service) and the
> `PixelOperator.ttf` font (public domain, from OLED_Stats).

Copy the folder into the shared folder:

```bash
cp -r ~/RaspberryPi_cluster/demo_setup/oled_cluster /clusterfs/
```

Create a virtual environment inside it and install the display driver,
[luma.oled](https://github.com/rm-hull/luma.oled). `--system-site-packages`
lets it use the Pillow and psutil installed by `apt` above:

```bash
cd /clusterfs/oled_cluster && python3 -m venv stats_env --system-site-packages
```
```bash
stats_env/bin/pip install luma.oled
```

> A virtual environment can't be moved after it's made (it stores absolute
> paths). If you move the folder, delete `stats_env` and create it again.

### 4. What the display shows

The screen rotates through three pages, 5 seconds each:

| Page | Shows |
|---|---|
| **Summary** | `PI CLUSTER  3/4 up`, running and pending SLURM jobs (`R:` / `PD:`), the login node's load and temperature, and how many compute nodes answer over SSH |
| **Compute nodes** | One line per node: name, SLURM state, load, temperature |
| **Login node** | The original OLED_Stats view: IP address, CPU %, memory, disk |

On the **Compute nodes** page:

| Column | Example | Meaning |
|---|---|---|
| Node | `n01` | `picluster-node01` |
| State | `idle` | From `sinfo`: `idle`, `busy` (allocated), `mix`, `drn` (drained), `DOWN` (not responding) |
| Load | `0.17` | 1-minute load average from SLURM. Each Pi has 4 cores, so `4.00` is fully busy; above 4 means work is waiting. Shows `-` when the node is down. |
| Temp | `45C` | CPU temperature, read over SSH. `--` if the node can't be reached. |

Node data is collected in a background thread every 5 seconds, so a slow or
dead node never freezes the screen.

**Settings** at the top of `cluster_stats.py`:

| Setting | Default | Meaning |
|---|---|---|
| `NODES` | node01–node04 | Compute nodes to show |
| `PAGE_SECONDS` | `5` | Time each page stays on screen |
| `POLL_SECONDS` | `5` | How often SLURM and node temperatures are refreshed |
| `I2C_ADDR` | `0x3C` | Display address from `i2cdetect` |

Two settings are environment variables, so you can change them in the service
file without editing the script:

| Variable | Values | Meaning |
|---|---|---|
| `OLED_DRIVER` | `sh1106` (default), `ssd1306` | Display chip |
| `OLED_ROTATION` | `0` (default), `2` | `2` flips the image 180° |

### 5. Test it by hand

```bash
cd /clusterfs/oled_cluster && stats_env/bin/python cluster_stats.py
```

The pages should start rotating. Press `Ctrl+C` to stop (the screen clears).

For a 0.96" SSD1306 screen, or to flip it upside down:

```bash
OLED_DRIVER=ssd1306 OLED_ROTATION=2 stats_env/bin/python cluster_stats.py
```

### 6. Install as a service

The service runs as `minhcluster` so it can use that user's SSH key to read
node temperatures.

```bash
sudo install -m 644 /clusterfs/oled_cluster/oled-cluster.service /etc/systemd/system/
```
```bash
sudo systemctl daemon-reload && sudo systemctl enable --now oled-cluster
```

If you needed `OLED_DRIVER` or `OLED_ROTATION` in step 5, add them under
`[Service]` in `/etc/systemd/system/oled-cluster.service`, for example
`Environment=OLED_ROTATION=2`, then run the command above again.

After editing `cluster_stats.py`, restart it:

```bash
sudo systemctl restart oled-cluster
```

### 7. Verify

```bash
systemctl is-active oled-cluster
```
```bash
journalctl -u oled-cluster -n 20 --no-pager
```

Reboot once and check the screen comes back by itself.

---

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Top line looks right, rest of the screen is random dots | Wrong driver: a 1.3" SH1106 driven as SSD1306 | Use `OLED_DRIVER=sh1106` (the default) |
| Image shifted 2 pixels sideways | Wrong driver the other way: SSD1306 driven as SH1106 | Set `OLED_DRIVER=ssd1306` |
| `3c` missing from `i2cdetect` | Wiring or I2C not enabled | Check SDA/SCL aren't swapped, VCC is on 3.3V, and `ls /dev/i2c-1` exists |
| Upside down | Mounting | `Environment=OLED_ROTATION=2` in the service |
| Every node shows `DOWN` and `--` | Nodes unreachable, or `slurmd` down on them | See [Part 4 troubleshooting](Part-4.md#troubleshooting-a-node-shows-down-after-power-on) or run [`demo_check.sh --fix`](Part-6-demo-check) |
| `err: ...` on screen | A reading failed (shown instead of crashing) | Check `journalctl -u oled-cluster` |
