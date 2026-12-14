#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;
source ./Scripts/Utils/Create_environment.sh;

source ./Scripts/Install/Gum.sh;
source ./Scripts/Install/Terraform.sh;
source ./Scripts/Install/Gcloud_CLI.sh;
source ./Scripts/Install/Multipass.sh;
source ./Scripts/Install/Ansible.sh;

source ./Scripts/Run/Multipass.sh;
source ./Scripts/Run/Terraform.sh;
source ./Scripts/Run/Gcloud_CLI.sh;
source ./Scripts/Run/Init_env.sh;
source ./Scripts/Run/Ansible.sh;

source ./Scripts/Tui/Home.sh;
source ./Scripts/Tui/Launch_animation.sh;

export GOOGLE_APPLICATION_CREDENTIALS="${PWD}/Secrets/key_gcloud_cli.json"

clear

run_intro_install
clear
render_home

vm=$(choose_one "What is the type of installation ?" "Local virtual machine" "Cloud virtual machine" "uninstall all packages");

if [ "$vm" = "Local virtual machine" ]; then
	launch_init_env;
	launch_init_vault local;
	
	clear
	render_header "LOCAL VM";

	launch_multipass;
	set_local_ansible;
	cd Ansible
	print_info "Enter your Ansible Vault master password to start the deployment."
	ansible-playbook site.yml --limit local --ask-vault-pass
	cd ..

elif [ "$vm" = "Cloud virtual machine" ]; then
	launch_init_env;
	launch_init_vault cloud;
	
	clear
	render_header "CLOUD VM";
	
	launch_gcloud_cli;
	launch_terraform;
	set_cloud_ansible;
	cd Ansible
	ansible cloud -m ansible.builtin.wait_for_connection -a "timeout=180"
	print_info "Enter your Ansible Vault master password to start the deployment."
	ansible-playbook site.yml --limit cloud --ask-vault-pass
	cd ..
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
	uninstall_ansible;
	uninstall_gum;
fi
