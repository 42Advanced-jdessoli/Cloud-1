#!/bin/bash

set -e

# VM sizing: MariaDB + PHP-FPM + phpMyAdmin + nginx fit in 1G, 2G is more comfortable
VM_CPUS=1
VM_MEMORY=1G
VM_DISK=5G

launch_multipass() {
	if [ -f "$HOME/.ssh/id_ed25519.pub" ]; then
		SSH_PUBLIC_KEY=$(cat "$HOME/.ssh/id_ed25519.pub")
	elif [ -f "$HOME/.ssh/id_rsa.pub" ]; then
		SSH_PUBLIC_KEY=$(cat "$HOME/.ssh/id_rsa.pub")
	else
		print_error "SSH public key not found."
		exit 1
	fi

	SSH_USER=$(read_default_from_file "Secrets/.env" "SSH_USER" "cloud1");

	export SSH_PUBLIC_KEY
	export SSH_USER

	envsubst < Multipass/config.template.yaml > Multipass/config.generated.yaml

	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "2");

	# local-1..N: same names as in the inventory written by set_local_ansible
	for (( i=1; i<=LIMITE; i++ )); do
		# already created (start.sh run again): keep it, Ansible will update it
		if multipass info "local-$i" >/dev/null 2>&1; then
			print_info "local-$i already exists";
			continue;
		fi
		multipass launch --name "local-$i" --cpus "$VM_CPUS" --memory "$VM_MEMORY" --disk "$VM_DISK" 22.04 --cloud-init ./Multipass/config.generated.yaml
	done
}
