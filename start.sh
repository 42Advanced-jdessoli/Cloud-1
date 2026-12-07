#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;
source ./Scripts/Utils/Create_environment.sh;
source ./Scripts/Install/Terraform.sh;
source ./Scripts/Install/Gcloud_CLI.sh;

clear

vm=$(choose_one "What is the type of installastion ?" "Local virtual machine" "Cloud virtual machine" "uninstall all packages");

if [ "$vm" = "Local virtual machine" ]; then
	print_info "Local virtual machine choose";
elif [ "$vm" = "Cloud virtual machine" ]; then
	clear

	###### INSTALL #######
	
	print_info "Cloud virtual machine choose";
	value=$(read_yes_no $'Here is the list of extensions to install: \n-[1] Terraform & Gcloud-CLI\n-[2] SSH\n-[3] Ansible & Python\nAre you sure to install them ' "y");
	if [ "$value" = "n" ]; then
		print_error "The installation is canceled.";
		exit 1;
	fi
	
	install_terraform;
	install_gcloud_cli;
	
	clear
	
	###### GCLOUD CLI #######
	
	print_info "You need to activated the API IAM google cloud [https://shorturl.at/X6O1g]";
	print_info $'Go to [https://shorturl.at/UvB65]\nYou see it : SERVICE_ACCOUNT_NAME@PROJECT_ID.iam.gserviceaccount.com or create a service account.';
	IAM_ACCOUNT=$(read_with_prompt $'Enter the IAM service account for google cloud' 'test-1234@1245237558.iam.gserviceaccount.com')

	write_env_kv Secrets/.env IAM_ACCOUNT=${IAM_ACCOUNT}

	IFS="@." read -r service_account_name project_id rest <<< "$IAM_ACCOUNT"

	if ! gcloud auth list --filter="status:ACTIVE" --format="value(account)" | grep -q .; then
		print_info "Google Cloud authentication required."
		gcloud auth login || {
			print_error "Google Cloud authentication failed."
			exit 1
		}
	fi

	if [ ! -f "Secrets/key_gcloud_cli.json" ]; then
		mkdir -p Secrets/
		gcloud config set project ${project_id}
		gcloud iam service-accounts keys create Secrets/key_gcloud_cli.json --iam-account=${IAM_ACCOUNT}

		print_done "IAM key create to Secrets/key_gcloud_cli.json";
	fi
	
	export GOOGLE_APPLICATION_CREDENTIALS="${PWD}/Secrets/key_gcloud_cli.json"

	###### TERRAFORM ######

	cd Terraform

	value=$(read_default_from_file "Terraform/terraform.tfvars" "project_id" "")
	if [ -n "$value" ]; then
		echo "project_id=\"$project_id\"" >> terraform.tfvars
	fi
	terraform init
	terraform apply
else
	export GOOGLE_APPLICATION_CREDENTIALS="${PWD}/Secrets/key_gcloud_cli.json"

	cd Terraform 
	terraform destroy 
	cd .. 
	if [ -f "Secrets/.env" ]; then
	value=$(read_default_from_file "Secrets/.env" "IAM_ACCOUNT" "")
		if [ -n "$value" ]; then
			clear_key_gcloud "${value}";
		fi
	fi
	rm -rf Secrets
	uninstall_terraform;
	uninstall_gcloud_cli;
fi
