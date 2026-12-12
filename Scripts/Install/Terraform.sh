#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;

# source : https://developer.hashicorp.com/terraform/tutorials/gcp-get-started/install-cli

install_terraform() {
	if command -v terraform >/dev/null 2>&1; then
		print_info "Terraform is already install";
	else 
		sudo apt-get update -qq && sudo apt-get install -qq -y gnupg software-properties-common
		
		if [ ! -f "/usr/share/keyrings/hashicorp-archive-keyring.gpg" ]; then
			wget -O- https://apt.releases.hashicorp.com/gpg | \
			gpg --dearmor | \
			sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
		
			gpg --no-default-keyring \
			--keyring /usr/share/keyrings/hashicorp-archive-keyring.gpg \
			--fingerprint

			echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release || lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
		fi

		sudo apt update -qq
		sudo apt-get install -qq -y terraform

		print_info "Terraform is install";
	fi
}

destroy_terraform() {
	if command -v terraform >/dev/null 2>&1; then
		cd Terraform 
		terraform destroy 
		cd .. 
	fi
}

uninstall_terraform() {
 	if command -v terraform >/dev/null 2>&1; then
		sudo apt-get remove -y -qq terraform
		print_info "Terraform is uninstall";
	else 
		print_info "Terraform is not install";
	fi
}