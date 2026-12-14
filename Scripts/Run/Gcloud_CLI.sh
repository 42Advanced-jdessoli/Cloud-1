#!/bin/bash

set -e

launch_gcloud_cli() {
	render_section "Google Cloud IAM" "Service Account"
	print_info $'1. Enable IAM API: https://shorturl.at/X6O1g\n2. Open Service Accounts: https://shorturl.at/UvB65\n   Copy SERVICE_ACCOUNT_NAME@PROJECT_ID.iam.gserviceaccount.com (or create one).'
	IAM_ACCOUNT=$(read_with_prompt $'Google Cloud IAM service account' "$(read_default_from_file "Secrets/.env" "IAM_ACCOUNT" "test-1234@1245237558.iam.gserviceaccount.com")")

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
}