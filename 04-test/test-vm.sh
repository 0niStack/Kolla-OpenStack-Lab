#!/usr/bin/env bash
# Boots a CirrOS VM and pings it from the router namespace.
set -euo pipefail
. "$(dirname "$0")/../scripts/env.sh"
. "$VENV/bin/activate"; . /etc/kolla/admin-openrc.sh
D="$(dirname "$0")"; IMG=cirros-0.6.2-x86_64-disk.img
[ -f "$D/$IMG" ] || curl -L -o "$D/$IMG" "https://download.cirros-cloud.net/0.6.2/$IMG"

openstack image show cirros >/dev/null 2>&1 || openstack image create cirros --disk-format qcow2 --container-format bare --public --file "$D/$IMG"
openstack flavor show lab.tiny >/dev/null 2>&1 || openstack flavor create lab.tiny --ram 256 --disk 1 --vcpus 1
openstack network show lab-ext >/dev/null 2>&1 || {
  openstack network create lab-ext --external --provider-network-type flat --provider-physical-network physnet1
  openstack subnet create lab-ext-subnet --network lab-ext --subnet-range 203.0.113.0/24 --gateway 203.0.113.1 \
    --allocation-pool start=203.0.113.10,end=203.0.113.50 --no-dhcp
}
openstack network show lab-net >/dev/null 2>&1 || {
  openstack network create lab-net
  openstack subnet create lab-subnet --network lab-net --subnet-range 10.10.0.0/24 --dns-nameserver 8.8.8.8
}
openstack router show lab-router >/dev/null 2>&1 || {
  openstack router create lab-router
  openstack router set lab-router --external-gateway lab-ext
  openstack router add subnet lab-router lab-subnet
}
SG=$(openstack security group list --project admin -f value -c ID -c Name | awk '$2=="default"{print $1; exit}')
openstack security group rule create --proto icmp "$SG" >/dev/null 2>&1 || true
openstack security group rule create --proto tcp --dst-port 22 "$SG" >/dev/null 2>&1 || true
openstack server show lab-vm >/dev/null 2>&1 || openstack server create lab-vm --image cirros --flavor lab.tiny --network lab-net --wait

VM_IP=$(openstack server show lab-vm -f json | python3 -c "import json,sys,re;print(re.search(r'(\d+\.\d+\.\d+\.\d+)',str(json.load(sys.stdin)['addresses'])).group(1))")
RID=$(openstack router show lab-router -f value -c id)
echo "VM $VM_IP, router $RID - waiting for boot (QEMU is slow)..."
for i in $(seq 1 24); do
  if sudo docker exec neutron_l3_agent ip netns exec "qrouter-$RID" ping -c1 -W2 "$VM_IP" >/dev/null 2>&1; then
    echo "OK: VM reachable"; openstack console log show lab-vm | tail -10; exit 0
  fi; sleep 15
done
echo "Not reachable yet: openstack console log show lab-vm"; exit 1
