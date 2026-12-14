#!/bin/bash

set -e

launch_terraform() {
	if [ -f "$HOME/.ssh/id_ed25519.pub" ]; then
    	SSH_PUBLIC_KEY=$(cat "$HOME/.ssh/id_ed25519.pub")
	elif [ -f "$HOME/.ssh/id_rsa.pub" ]; then
		SSH_PUBLIC_KEY=$(cat "$HOME/.ssh/id_rsa.pub")
	else
		print_error "SSH public key not found."
		exit 1
	fi

	SSH_USER=$(read_default_from_file "Secrets/.env" "SSH_USER" "cloud1");

	export TF_VAR_ssh_public_key="${SSH_PUBLIC_KEY}"
	export TF_VARS_ssh_user="${SSH_USER}"

	cd Terraform

	value=$(read_default_from_file "Terraform/terraform.tfvars" "project_id" "")
	if [ -n "$value" ]; then
		echo "project_id=\"$project_id\"" >> terraform.tfvars
	fi

	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3");
	ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "cloud");

	INSTANCES="[";
	for (( i=1; i<=LIMITE; i++ )); do
		INSTANCES+="\"ANSIBLE_VM_NAME-$i\""
		if (( i!=LIMITE )); then
			INSTANCES+=",";
		fi
	done
	INSTANCES+="]";

	write_env_kv Secrets/.env MARIADB_DATABASE=${MARIADB_DATABASE} MARIADB_USER=${MARIADB_USER} MARIADB_APP_IMAGE=${MARIADB_APP_IMAGE} 

	envsubst < config.template.yaml > config.generated.yaml

	terraform init
	terraform apply -auto-approve
	cd ..
}