#!/usr/bin/env bash
# Prepares this VM: packages, hostname resolution, swap, external NIC.
set -euo pipefail
. "$(dirname "$0")/../scripts/env.sh"
echo "NIC=$NETWORK_IFACE IP=$HOST_IP EXT=$EXTERNAL_IFACE"

sudo apt-get update
sudo apt-get install -y chrony git curl gcc python3-dev python3-venv python3-pip libffi-dev libssl-dev
sudo systemctl enable --now chrony

# kolla prechecks reject a hostname that resolves to 127.x
H=$(hostname)
sudo sed -i '/^127\.0\.1\.1/d' /etc/hosts
grep -q "$HOST_IP $H" /etc/hosts || echo "$HOST_IP $H" | sudo tee -a /etc/hosts >/dev/null
echo "manage_etc_hosts: false" | sudo tee /etc/cloud/cloud.cfg.d/99-kolla-hosts.cfg >/dev/null

if ! swapon --show | grep -q /swapfile; then
  [ -f /swapfile ] || { sudo fallocate -l "${SWAP_GB}G" /swapfile; sudo chmod 600 /swapfile; sudo mkswap /swapfile; }
  sudo swapon /swapfile
  grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null
fi

if [ ! -e "/sys/class/net/$EXTERNAL_IFACE" ]; then
  printf '[NetDev]\nName=%s\nKind=dummy\n' "$EXTERNAL_IFACE" | sudo tee "/etc/systemd/network/10-$EXTERNAL_IFACE.netdev" >/dev/null
  printf '[Match]\nName=%s\n[Network]\nLinkLocalAddressing=no\n' "$EXTERNAL_IFACE" | sudo tee "/etc/systemd/network/10-$EXTERNAL_IFACE.network" >/dev/null
  sudo systemctl restart systemd-networkd; sleep 2
fi
sudo ip link set "$EXTERNAL_IFACE" up
free -h; df -h /
