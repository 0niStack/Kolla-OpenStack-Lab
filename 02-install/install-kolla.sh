#!/usr/bin/env bash
# Installs kolla-ansible in a venv and writes /etc/kolla config.
set -euo pipefail
. "$(dirname "$0")/../scripts/env.sh"
ANSIBLE_SPEC="${ANSIBLE_SPEC:->=2.17,<2.19}"

[ -d "$VENV" ] || python3 -m venv "$VENV"
. "$VENV/bin/activate"
pip install -U pip
pip install "git+https://opendev.org/openstack/kolla-ansible@stable/${OPENSTACK_RELEASE}"
command -v ansible >/dev/null || pip install "ansible-core${ANSIBLE_SPEC}"
pip install python-openstackclient

sudo mkdir -p /etc/kolla && sudo chown "$USER:$USER" /etc/kolla
[ -f /etc/kolla/passwords.yml ] || cp "$VENV/share/kolla-ansible/etc_examples/kolla/passwords.yml" /etc/kolla/
kolla-genpwd
kolla-ansible install-deps

cat > /etc/kolla/globals.yml <<G
---
kolla_base_distro: "ubuntu"
openstack_release: "${OPENSTACK_RELEASE}"
kolla_container_engine: "docker"

# All-in-one: no HAProxy/keepalived, "VIP" = this host
enable_haproxy: "no"
kolla_internal_vip_address: "${HOST_IP}"
network_interface: "${NETWORK_IFACE}"
neutron_external_interface: "${EXTERNAL_IFACE}"
neutron_plugin_agent: "openvswitch"

# No nested virtualization on AWS
nova_compute_virt_type: "qemu"

# Smallest useful OpenStack
enable_openstack_core: "yes"
enable_horizon: "yes"
enable_cinder: "no"
enable_heat: "no"
G
cp "$VENV/share/kolla-ansible/ansible/inventory/all-in-one" "$(dirname "$0")/../all-in-one"
echo "Done. Next: make bootstrap"
