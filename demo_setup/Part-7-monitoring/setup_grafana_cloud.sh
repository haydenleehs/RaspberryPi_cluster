#!/usr/bin/env bash
# Send the cluster's metrics to Grafana Cloud as well as the local Grafana.
# Prometheus on the login node pushes (remote_write) a small, filtered set of
# metrics, so you can open the Pi Cluster dashboard from anywhere.
#
# Run on picluster-login as minhcluster:   ./setup_grafana_cloud.sh
# Re-run it to change the URL, user or token.  Undo:  ./setup_grafana_cloud.sh --remove
#
# You need, from grafana.com -> your stack -> Prometheus -> "Details":
#   - Remote Write Endpoint  (https://prometheus-....grafana.net/api/prom/push)
#   - Username / Instance ID (a number)
#   - A token with the metrics:write scope ("Generate now" on the same page)
# The token is typed hidden and stored only in grafana-cloud/token (not in git).

set -euo pipefail
cd "$(dirname "$0")"
CONF=prometheus/prometheus.yml
DIR=grafana-cloud

write_block() {   # $1 = remote write URL, or empty to remove the block
  URL="$1" python3 -I - "$CONF" <<'EOF'
import os, re, sys
path, url = sys.argv[1], os.environ["URL"]
text = open(path).read()
text = re.sub(r"\n?# BEGIN grafana-cloud.*?# END grafana-cloud\n", "\n", text, flags=re.S).rstrip("\n") + "\n"
if url:
    text += f"""
# BEGIN grafana-cloud (managed by setup_grafana_cloud.sh)
remote_write:
  - url: {url}
    basic_auth:
      username_file: /etc/prometheus/grafana-cloud/username
      password_file: /etc/prometheus/grafana-cloud/token
    # Send only what the Pi Cluster dashboard uses (about 20 series per Pi),
    # which keeps the cluster far inside the free tier's 10k series.
    write_relabel_configs:
      - source_labels: [__name__, device, mountpoint, mode]
        regex: >-
          (up|node_memory_(MemAvailable|MemTotal)_bytes|node_hwmon_temp_celsius|node_load(1|5|15)|node_cpu_scaling_frequency_hertz);.*|node_network_(receive|transmit)_bytes_total;eth0;;|node_filesystem_(avail|size)_bytes;[^;]*;/;|node_cpu_seconds_total;;;idle
        action: keep
# END grafana-cloud
"""
# Write in place (same inode) so the container's bind mount sees the change.
with open(path, "r+") as f:
    f.seek(0); f.write(text); f.truncate()
EOF
}

restart_and_check() {
  docker compose up -d prometheus >/dev/null 2>&1 || return 1
  docker exec prometheus promtool check config /etc/prometheus/prometheus.yml >/dev/null || return 1
  docker restart prometheus >/dev/null || return 1
}

if [ "${1:-}" = "--remove" ]; then
  cp "$CONF" "$CONF.bak"
  write_block ""
  restart_and_check
  sudo rm -f "$DIR/token" "$DIR/username"
  echo "Grafana Cloud link removed; the local dashboard is unchanged."
  exit 0
fi

echo "Grafana Cloud details (grafana.com -> your stack -> Prometheus -> Details)"
read -rp  "Remote Write Endpoint: " URL
read -rp  "Username / Instance ID: " USER_ID
read -rsp "Token (hidden): " TOKEN; echo
URL="${URL// /}"; USER_ID="${USER_ID// /}"
[[ "$URL" =~ ^https://[^/]+/api/prom/push$ ]] || { echo "That URL should look like https://prometheus-....grafana.net/api/prom/push"; exit 1; }
[[ "$USER_ID" =~ ^[0-9]+$ ]] || { echo "The username / instance ID should be a number"; exit 1; }
[ -n "$TOKEN" ] || { echo "No token entered"; exit 1; }

# Credentials: readable only by the Prometheus container's user (nobody, 65534).
mkdir -p "$DIR"
[ -w "$DIR" ] || sudo chown "$(id -u):$(id -g)" "$DIR"
sudo rm -f "$DIR/token" "$DIR/username"
printf '%s' "$USER_ID" > "$DIR/username"
( umask 077; printf '%s' "$TOKEN" > "$DIR/token" )
unset TOKEN
sudo chown 65534:65534 "$DIR/token" && sudo chmod 400 "$DIR/token"
chmod 644 "$DIR/username"

cp "$CONF" "$CONF.bak"
write_block "$URL"
if ! restart_and_check; then
  echo "Prometheus rejected the new config; restoring the old one."
  cp "$CONF.bak" "$CONF"; docker restart prometheus >/dev/null; exit 1
fi

echo -n "Waiting 45 s for the first pushes"
for _ in $(seq 9); do sleep 5; echo -n .; done; echo
q() { curl -s -G http://127.0.0.1:9090/api/v1/query --data-urlencode "query=$1" |
      python3 -c 'import sys,json; r=json.load(sys.stdin)["data"]["result"]; print(int(float(r[0]["value"][1])) if r else 0)'; }
SENT=$(q 'sum(prometheus_remote_storage_samples_total)')
FAILED=$(q 'sum(prometheus_remote_storage_samples_failed_total)')
if [ "$SENT" -gt 0 ] && [ "$FAILED" -eq 0 ]; then
  echo "OK: $SENT samples sent to Grafana Cloud, none failed."
else
  echo "Problem: $SENT sent, $FAILED failed. Last Prometheus messages:"
  docker logs --since 2m prometheus 2>&1 | grep -iE 'remote|error' | tail -5
  exit 1
fi
