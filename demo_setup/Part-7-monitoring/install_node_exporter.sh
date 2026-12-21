#!/usr/bin/env bash
# Install prometheus-node-exporter (port 9100) on the login node and every
# compute node, so Prometheus can scrape them. Run on picluster-login as
# minhcluster. Safe to re-run: nodes that already have it are just checked.
#
# Usage:  ./install_node_exporter.sh                 # all nodes
#         ./install_node_exporter.sh picluster-node02  # just one

set -u
NODES="${*:-picluster-node01 picluster-node02 picluster-node03 picluster-node04}"
SSH="ssh -o BatchMode=yes -o ConnectTimeout=5"
INSTALL='sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends prometheus-node-exporter >/dev/null &&
         sudo systemctl enable --now prometheus-node-exporter >/dev/null 2>&1 &&
         systemctl is-active prometheus-node-exporter'

if [ $# -eq 0 ]; then
  printf '%-18s ' "$(hostname)"
  bash -c "$INSTALL" || echo "FAILED"
fi

for n in $NODES; do
  printf '%-18s ' "$n"
  if ! $SSH "$n" true 2>/dev/null; then echo "unreachable (skipped)"; continue; fi
  $SSH "$n" "$INSTALL" 2>/dev/null || echo "FAILED (try: ssh $n 'sudo apt-get update')"
done

echo
echo "Check: curl -s http://10.0.0.2:9100/metrics | head"
