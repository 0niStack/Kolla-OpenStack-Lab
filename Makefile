VENV ?= $(HOME)/kolla-venv
K = . $(VENV)/bin/activate && kolla-ansible
INV = -i all-in-one

.PHONY: all prepare install bootstrap prechecks pull deploy post-deploy test status password destroy

all: prepare install bootstrap prechecks pull deploy post-deploy test

prepare:
	./01-prepare/prepare.sh
install:
	./02-install/install-kolla.sh
bootstrap:
	$(K) bootstrap-servers $(INV)
prechecks:
	$(K) prechecks $(INV)
pull:
	$(K) pull $(INV)
deploy:
	$(K) deploy $(INV)
post-deploy:
	$(K) post-deploy $(INV)
test:
	./04-test/test-vm.sh
status:
	sudo docker ps --format '{{.Names}}: {{.Status}}' | sort
password:
	@grep keystone_admin_password /etc/kolla/passwords.yml
destroy:
	$(K) destroy $(INV) --yes-i-really-really-mean-it
