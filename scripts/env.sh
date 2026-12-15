# sourced by other scripts
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ -f "$ROOT/lab.env" ] && set -a && . "$ROOT/lab.env" && set +a
OPENSTACK_RELEASE="${OPENSTACK_RELEASE:-2025.1}"
VENV="${VENV:-$HOME/kolla-venv}"; VENV="${VENV/#\~/$HOME}"
SWAP_GB="${SWAP_GB:-8}"
EXTERNAL_IFACE="${EXTERNAL_IFACE:-ext0}"
NETWORK_IFACE="${NETWORK_IFACE:-$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="dev") print $(i+1)}' | head -1)}"
HOST_IP="${HOST_IP:-$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -1)}"
