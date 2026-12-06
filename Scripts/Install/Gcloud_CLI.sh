#!/bin/bash

set -e

source ./Scripts/Utils/User_input.sh;

# source : https://docs.cloud.google.com/sdk/docs/install-sdk?hl=fr#deb

install_gcloud_cli() {
	if command -v gcloud >/dev/null 2>&1; then
		print_info "Gcloud-CLI is already install";
	else 
		sudo apt-get update -qq && sudo apt-get install -y -qq ca-certificates gnupg curl
		
		if [ ! -f "/usr/share/keyrings/cloud.google.gpg" ]; then
			curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg
			echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee -a /etc/apt/sources.list.d/google-cloud-sdk.list
		fi
		
		sudo apt-get update -qq && sudo apt-get install -qq google-cloud-cli

		print_info "Gcloud-CLI is install";
	fi
}

# le flag -qq c'est pour retirer les logs
uninstall_gcloud_cli() {
 	if command -v gcloud >/dev/null 2>&1; then
		sudo apt-get remove -y -qq google-cloud-cli
		print_info "Gcloud-CLI is uninstall";
	else 
		print_info "Gcloud-CLI is not install";
	fi
}