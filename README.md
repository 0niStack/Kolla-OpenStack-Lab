# kolla-aio-lab - learn Kolla-Ansible on ONE VM (all-in-one)

Kolla builds OpenStack services as Docker images; Kolla-Ansible deploys them with Ansible.
Here every service (Keystone, Glance, Nova, Neutron, Horizon, MariaDB, RabbitMQ...) runs as a container on a single VM.

## VM size
Recommended: **8 GB RAM, 2+ vCPU, 40 GB disk** (AWS `t3.large`). A 4 GB `t3.medium` / 30 GiB disk is
below the minimum: it may work with the 8 GB swap file this lab creates, but expect slowness or OOM.
Ubuntu 24.04, SSH user with passwordless sudo. Security group: allow TCP 80 (Horizon) from you.

## Run on the VM
```bash
make prepare      # swap, hostname, dummy external NIC (auto-detects NIC/IP)
make install      # kolla-ansible + openstack client, /etc/kolla config
make bootstrap    # installs Docker
make prechecks
make pull         # download images (10-20 min)
make deploy       # 20-40 min
make post-deploy  # /etc/kolla/admin-openrc.sh
make test         # boots a CirrOS VM, pings it
make password     # admin password -> http://<vm-ip>  (user admin)
```
Or all at once: `make all`.

## Things to explore (the learning part)
- `/etc/kolla/globals.yml` - change a setting (e.g. `enable_heat: "yes"`), then `make deploy`.
- `sudo docker ps` / `make status` - one container per service; `sudo docker logs nova_api`.
- `/etc/kolla/config/` - override a service's config file (e.g. `nova.conf`) and redeploy.
- `kolla-ansible deploy --tags nova -i all-in-one` - redeploy only one service.
- `source /etc/kolla/admin-openrc.sh; openstack service list; openstack hypervisor list`.
- `make destroy` wipes everything so you can start over.

## Notes
- QEMU emulation (no nested virt on AWS): VMs boot slowly. Floating IPs aren't reachable from outside; the test pings via the router namespace.
- If the install complains about versions, match `OPENSTACK_RELEASE` / `ANSIBLE_SPEC` to the Kolla-Ansible docs for that release.
