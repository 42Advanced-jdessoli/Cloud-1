#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;
source ./Scripts/Install/Terraform.sh;
source ./Scripts/Install/Gcloud_CLI.sh;

vm=$(choose_one "What is the type of installastion ?" "Local virtual machine" "Cloud virtual machine" "uninstall all packages");

if [ "$vm" = "Local virtual machine" ]; then
	print_info "Local virtual machine choose";
elif [ "$vm" = "Cloud virtual machine" ]; then
	print_info "Cloud virtual machine choose";
	value=$(read_yes_no $'Here is the list of extensions to install: \n-[1] Terraform & Gcloud-CLI\n-[2] SSH\n-[3] Ansible & Python\nAre you sure to install them ' "y");
	if [ "$value" = "n" ]; then
		print_error "The installation is canceled.";
		exit 1;
	fi
	
	install_terraform;
	install_gcloud_cli;
else
	uninstall_terraform;
	uninstall_gcloud_cli;
fi
