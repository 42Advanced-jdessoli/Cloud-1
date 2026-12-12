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
		
		sudo apt-get update -qq && sudo apt-get install -y -qq google-cloud-cli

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

clear_key_gcloud() {
	local iam_account="${1:?Usage: clear_key_gcloud <service-account-email>}"
	local key_ids key_id

	key_ids=$(gcloud iam service-accounts keys list \
		--iam-account="${iam_account}" \
		--managed-by=user \
		--format="value(name.basename())")

	if [ -z "$key_ids" ]; then
		print_info "No user-managed keys to delete for ${iam_account}.";
		return 0;
	fi

	for key_id in $key_ids; do
		gcloud iam service-accounts keys delete "$key_id" \
			--iam-account="${iam_account}" \
			--quiet
		print_done "Key ${key_id} deleted.";
	done
}

destroy_key_gcloud() {
	if [ -f "Secrets/.env" ]; then
	value=$(read_default_from_file "Secrets/.env" "IAM_ACCOUNT" "")
		if [ -n "$value" ]; then
			value_yn=$(read_yes_no $'Do you want to delete google credential key ?' "n");
				if [ "$value_yn" = "n" ]; then
					return 0;
				fi
			clear_key_gcloud "${value}";
		fi
	fi
}