#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;
source ./Scripts/Utils/Create_environment.sh;

source ./Scripts/Install/Terraform.sh;
source ./Scripts/Install/Gcloud_CLI.sh;
source ./Scripts/Install/Multipass.sh;

source ./Scripts/Run/Multipass.sh;
source ./Scripts/Run/Terraform.sh;
source ./Scripts/Run/Gcloud_CLI.sh;

source ./Scripts/Tui/Home.sh;
source ./Scripts/Tui/Launch_animation.sh;

export GOOGLE_APPLICATION_CREDENTIALS="${PWD}/Secrets/key_gcloud_cli.json"

clear

run_intro_install
clear
render_home

vm=$(choose_one "What is the type of installation ?" "Local virtual machine" "Cloud virtual machine" "uninstall all packages");

if [ "$vm" = "Local virtual machine" ]; then
	
	clear
	render_header "LOCAL VM";

	install_multipass;
	
	clear
	launch_multipass;

elif [ "$vm" = "Cloud virtual machine" ]; then
	clear

	###### INSTALL #######
	
	render_header "CLOUD VM";
	value=$(read_yes_no $'Here is the list of extensions to install: \n-[1] Terraform & Gcloud-CLI\n-[2] SSH\n-[3] Ansible & Python\nAre you sure to install them ' "y");
	if [ "$value" = "n" ]; then
		print_error "The installation is canceled.";
		exit 1;
	fi
	
	install_terraform;
	install_gcloud_cli;
	
	clear
	
	launch_gcloud_cli;
	launch_terraform;
else
	clear
	render_header "UNINSTALL";
	
	destroy_terraform;
	destroy_key_gcloud;
	destroy_multipass;
	
	rm -rf Secrets

	uninstall_terraform;
	uninstall_gcloud_cli;
	uninstall_multipass;
fi
