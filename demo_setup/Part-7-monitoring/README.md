# Part 7: Monitoring: Grafana Dashboard

A live **Pi Cluster** dashboard in Grafana that shows every Pi at a glance:
which nodes are up, free memory, temperature, CPU load, plus CPU usage, clock
speed (throttling), cluster network traffic and SD card space.

```
 every Pi (login + node01–04)          picluster-login (Docker)
┌──────────────────────────┐        ┌──────────────────────────────┐
│ prometheus-node-exporter │ :9100  │ Prometheus  127.0.0.1:9090   │
│ (CPU, memory, temp, net) │ ─────► │   scrapes every 10 s, 30 days│
└──────────────────────────┘        │ Grafana     0.0.0.0:3000     │ ◄── browser
                                    └──────────────────────────────┘
```

| File | What it is |
|---|---|
| [`install_node_exporter.sh`](install_node_exporter.sh) | Installs `prometheus-node-exporter` on the login node and all compute nodes over SSH |
| [`docker-compose.yml`](docker-compose.yml) | Runs Prometheus and Grafana on the login node |
| [`prometheus/prometheus.yml`](prometheus/prometheus.yml) | Which Pis to scrape, and the short `host` names shown on the dashboard |
| [`grafana/dashboards/pi-cluster.json`](grafana/dashboards/pi-cluster.json) | The dashboard itself |
| `grafana/provisioning/` | Tells Grafana where Prometheus is and to load the dashboard automatically |
| [`setup_grafana_cloud.sh`](setup_grafana_cloud.sh) | Optional: also send the metrics to Grafana Cloud |
| `.env` | The Grafana admin password (created on the login node, **not** in git) |
| `grafana-cloud/` | Your Grafana Cloud username and token, if you set that up (**not** in git) |

---

## Setup

Run everything on **picluster-login** as `minhcluster`, from this folder:

```bash
cd ~/RaspberryPi_cluster/demo_setup/Part-7-monitoring
```

**1. Install the metrics exporter on every Pi** (compute nodes must be on):

```bash
./install_node_exporter.sh
```

Each line should end with `active`. A node that was off can be done later with
`./install_node_exporter.sh picluster-node02`.

**2. Install Docker Compose** (once):

```bash
sudo apt install -y docker-compose
```

**3. Set a Grafana admin password** (once). This makes a random one:

```bash
echo "GRAFANA_ADMIN_PASSWORD=$(openssl rand -base64 18 | tr -d '/+=' | cut -c1-16)" > .env && chmod 600 .env
```

**4. Start Prometheus and Grafana:**

```bash
docker compose up -d
```

Both containers restart automatically when the login node reboots.

---

## Open the dashboard

From a laptop on the cluster switch, or on the same Wi-Fi as the login node:

- `http://10.0.0.1:3000` (cluster LAN), or
- `http://<login node Wi-Fi IP>:3000` (find it with `hostname -I`)

Log in as **admin** with the password from `.env` (`cat .env`). The Pi Cluster
dashboard is the home page.

For a demo screen, add `?kiosk` to the URL to hide the Grafana menus:
`http://10.0.0.1:3000/d/pi-cluster/pi-cluster?kiosk`

### What the panels show

| Panel | Metric | Notes |
|---|---|---|
| Nodes | `up` | Red **DOWN** = Pi off, unplugged or exporter stopped |
| Available Memory | `node_memory_MemAvailable_bytes` | Red below 1 GiB, yellow below 2 GiB |
| Hosts Temperature | SoC temperature | Yellow 60 °C, orange 70 °C, red 80 °C (where a Pi 4B starts throttling) |
| CPU Load | `node_load1` / `5` / `15` | Pick the average at the top. 4.0 (dashed line) = all 4 cores busy |
| CPU Usage | non-idle CPU % | Averaged over the 4 cores |
| CPU Clock | core frequency | Below 1.8 GHz during a job = thermal throttling |
| Cluster Network | `eth0` bytes/s | Received above zero, sent below; gigabit maxes out near 117 MB/s |
| SD Card Used | root filesystem % | Yellow 75 %, red 90 % |

Try it during a demo: `sbatch --job-name=aero-16 --nodes=4 --ntasks=16 /clusterfs/aero/aero.sh`
and watch load, CPU usage and temperature climb on all four compute nodes.

---

## Grafana Cloud (optional): see the dashboard from anywhere

The local Grafana is only reachable on the cluster network. With a (free)
Grafana Cloud account, Prometheus can also **push** the metrics to the cloud,
so the same dashboard works from any browser. The cluster still doesn't need
to accept incoming connections.

Only the ~20 series per Pi that the dashboard uses are sent (about 100 for the
whole cluster), far inside the free tier's 10,000. They're tagged
`cluster="picluster"`.

**1. Get the details** at grafana.com → *My Account* → your stack →
**Prometheus → Details**:

- *Remote Write Endpoint*: `https://prometheus-....grafana.net/api/prom/push`
- *Username / Instance ID*: a number
- A token: *Generate now* (scope **metrics:write**)

**2. Run the setup script** on the login node and paste the three values
(the token is typed hidden and stored only in `grafana-cloud/token`, which isn't in git):

```bash
./setup_grafana_cloud.sh
```

It should end with `OK: ... samples sent to Grafana Cloud, none failed.`

**3. Import the dashboard** in your Grafana Cloud stack: *Dashboards → New →
Import → Upload dashboard JSON file*, pick `grafana/dashboards/pi-cluster.json`,
then *Import*. If the panels are empty, pick your `grafanacloud-…-prom` source
in the **Data source** menu at the top.

To stop sending: `./setup_grafana_cloud.sh --remove`.

---

## Changing things

- **Edit the dashboard in the browser:** changes can be saved in Grafana. To keep
  them in this repo, use *Export → Export as JSON* and replace
  `grafana/dashboards/pi-cluster.json`. Grafana picks up file changes within 30 s.
- **Add or rename a node:** edit `prometheus/prometheus.yml`, then
  `docker restart prometheus`.
- **Reset the admin password:**
  `docker exec grafana grafana cli admin reset-admin-password <new-password>`

## Troubleshooting

| Problem | Fix |
|---|---|
| A node shows **DOWN** | `ssh picluster-node0X systemctl status prometheus-node-exporter`; if it's not installed, rerun step 1 for that node |
| Dashboard says *No data* | `docker compose ps` (both should be `Up`); `docker logs prometheus` |
| Can't open port 3000 | Check Grafana is running: `curl -sI localhost:3000` on the login node |
| See what Prometheus scrapes | `ssh -L 9090:localhost:9090 minhcluster@10.0.0.1`, then open `http://localhost:9090/targets` on your laptop |

Stop everything with `docker compose down`. Metrics history stays in the Docker
volumes; `docker compose down -v` deletes it.
