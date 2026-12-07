#!/bin/bash

set -e

launch_terraform() {
	cd Terraform

	value=$(read_default_from_file "Terraform/terraform.tfvars" "project_id" "")
	if [ -n "$value" ]; then
		echo "project_id=\"$project_id\"" >> terraform.tfvars
	fi
	terraform init
	terraform apply
}