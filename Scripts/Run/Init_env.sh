#!/bin/bash

set -e

_env_default() {
	read_default_from_file "Secrets/.env" "$1" "$(read_default_from_file ".env.template" "$1" "$2")"
}

launch_init_env() {
	clear
	render_header "ENVIRONMENT CONFIGURATION"

	render_section "MariaDB" "1/5"
	MARIADB_DATABASE=$(read_with_prompt $'MariaDB database name' "$(_env_default MARIADB_DATABASE wordpress)");
	MARIADB_USER=$(read_with_prompt $'MariaDB username' "$(_env_default MARIADB_USER user)");
	MARIADB_APP_IMAGE=$(read_with_prompt $'MariaDB Docker image' "$(_env_default MARIADB_APP_IMAGE mariadb:11.4)");

	render_section "Nginx" "2/5"
	NGINX_APP_IMAGE=$(read_with_prompt $'Nginx Docker image' "$(_env_default NGINX_APP_IMAGE nginx:1.27-alpine)");

	render_section "WordPress" "3/5"
	WORDPRESS_USER=$(read_with_prompt $'WordPress author username' "$(_env_default WORDPRESS_USER user)");
	WORDPRESS_USER_EMAIL=$(read_with_prompt $'WordPress author email' "$(_env_default WORDPRESS_USER_EMAIL user@user.fr)");
	WORDPRESS_ADMIN=$(read_with_prompt $'WordPress admin username' "$(_env_default WORDPRESS_ADMIN admin)");
	WORDPRESS_ADMIN_EMAIL=$(read_with_prompt $'WordPress admin email' "$(_env_default WORDPRESS_ADMIN_EMAIL admin@admin.fr)");
	WORDPRESS_SITE_NAME=$(read_with_prompt $'WordPress site name' "$(_env_default WORDPRESS_SITE_NAME cloud-1)");
	WORDPRESS_APP_IMAGE=$(read_with_prompt $'WordPress Docker image' "$(_env_default WORDPRESS_APP_IMAGE wordpress:6-php8.3-fpm-alpine)");
	WORDPRESS_APP_IMAGE_WPCLI=$(read_with_prompt $'WordPress WP-CLI Docker image' "$(_env_default WORDPRESS_APP_IMAGE_WPCLI wordpress:cli-php8.3)");

	render_section "phpMyAdmin" "4/5"
	PHPADMINER_APP_IMAGE=$(read_with_prompt $'phpMyAdmin Docker image' "$(_env_default PHPADMINER_APP_IMAGE phpmyadmin:5)");

	render_section "Virtual Machines & SSH" "5/5"
	ANSIBLE_VM_NAME=$(read_with_prompt $'VM base name' "$(_env_default ANSIBLE_VM_NAME cloud1)");
	SSH_USER=$(read_with_prompt $'SSH username' "$(_env_default SSH_USER cloud1)");
	VM_NUMBER=$(read_with_prompt $'Number of VMs' "$(_env_default VM_NUMBER 2)");

	if ! [[ "$VM_NUMBER" =~ ^[0-9]+$ ]] || (( VM_NUMBER < 1 || VM_NUMBER > 10 )); then
		VM_NUMBER=3
	fi

	ANSIBLE_PATH_TO_SSH_KEY=$(resolve_ssh_public_key_path) || print_error "SSH public key not found."

	write_env_kv Secrets/.env "MARIADB_DATABASE=${MARIADB_DATABASE}" "MARIADB_USER=${MARIADB_USER}" "MARIADB_APP_IMAGE=${MARIADB_APP_IMAGE}" \
		"NGINX_APP_IMAGE=${NGINX_APP_IMAGE}" \
		"WORDPRESS_SITE_NAME=${WORDPRESS_SITE_NAME}" \
		"WORDPRESS_USER=${WORDPRESS_USER}" "WORDPRESS_USER_EMAIL=${WORDPRESS_USER_EMAIL}" \
		"WORDPRESS_ADMIN=${WORDPRESS_ADMIN}" "WORDPRESS_ADMIN_EMAIL=${WORDPRESS_ADMIN_EMAIL}" \
		"WORDPRESS_APP_IMAGE=${WORDPRESS_APP_IMAGE}" "WORDPRESS_APP_IMAGE_WPCLI=${WORDPRESS_APP_IMAGE_WPCLI}" \
		"PHPADMINER_APP_IMAGE=${PHPADMINER_APP_IMAGE}" \
		"VM_NUMBER=${VM_NUMBER}" \
		"ANSIBLE_PATH_TO_SSH_KEY=${ANSIBLE_PATH_TO_SSH_KEY}" "ANSIBLE_VM_NAME=${ANSIBLE_VM_NAME}" "SSH_USER=${SSH_USER}"
}

launch_init_vault() {
	local mode="${1:-cloud}"
	clear
	render_header "VAULT SECRETS"

	# changing the passwords of an already deployed database breaks WordPress: keep them by default
	if [ -f "Secrets/vault.yml" ] && [ "$(read_yes_no "Keep the existing secrets (Secrets/vault.yml)?" "y")" = "y" ]; then
		return 0;
	fi

	render_section "Passwords & Tokens" "Leave empty to auto-generate"

	VAULT_MARIADB_PASSWORD=$(read_password $'MariaDB user password');
	VAULT_MARIADB_ROOT_PASSWORD=$(read_password $'MariaDB root password');
	VAULT_WORDPRESS_ADMIN_PASSWORD=$(read_password $'WordPress admin password');
	VAULT_WORDPRESS_USER_PASSWORD=$(read_password $'WordPress author password');

	VAULT_DUCKDNS_TOKEN=""
	if [ "$mode" = "cloud" ]; then
		VAULT_DUCKDNS_TOKEN=$(read_password $'DuckDNS token (https://www.duckdns.org/)' "optional");
		VAULT_DUCKDNS_ASKED=1
	fi

	rm -f Secrets/vault.yml;

	write_yaml_kv Secrets/vault.yml "vault_mariadb_password: ${VAULT_MARIADB_PASSWORD}" "vault_mariadb_root_password: ${VAULT_MARIADB_ROOT_PASSWORD}" \
		"vault_wordpress_admin_password: ${VAULT_WORDPRESS_ADMIN_PASSWORD}" "vault_wordpress_user_password: ${VAULT_WORDPRESS_USER_PASSWORD}" \
		"vault_duckdns_token: ${VAULT_DUCKDNS_TOKEN:-\"\"}"

	print_info "Enter a master password to encrypt Secrets/vault.yml with ansible-vault."
	ansible-vault encrypt Secrets/vault.yml;
}
