#!/bin/bash

set -e

launch_multipass() {
	if [ -f "$HOME/.ssh/id_ed25519.pub" ]; then
    	SSH_PUBLIC_KEY=$(cat "$HOME/.ssh/id_ed25519.pub")
	elif [ -f "$HOME/.ssh/id_rsa.pub" ]; then
		SSH_PUBLIC_KEY=$(cat "$HOME/.ssh/id_rsa.pub")
	else
		print_error "SSH public key not found."
		exit 1
	fi

	export SSH_PUBLIC_KEY

	envsubst < Multipass/config.template.yaml > Multipass/config.generated.yaml

	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3");
	
	for (( i=1; i<=LIMITE; i++ )); do
		ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "local");
		multipass launch --name "$ANSIBLE_VM_NAME-$i" --cpus 4 --memory 3G --disk 10G 22.04 --cloud-init ./Multipass/config.generated.yaml
	done
}