#!/bin/bash

set -e

launch_init_env() {
	#### MARIADB #####
	MARIADB_DATABASE=$(read_with_prompt $'Enter the MARIADB_DATABASE name' 'wordpress');
	MARIADB_USER=$(read_with_prompt $'Enter the MARIADB_USER name' 'user');
	MARIADB_APP_IMAGE=$(read_with_prompt $'Enter the MARIADB_APP_IMAGE' 'mariadb:11.4');
	########### NGINX ######
	NGINX_APP_IMAGE=$(read_with_prompt $'Enter the NGINX_APP_IMAGE' 'nginx:1.27-alpine');
	########### WORDPRESS #####
	WORDPRESS_USER=$(read_with_prompt $'Enter the WORDPRESS_USER name' 'user');
	WORDPRESS_USER_EMAIL=$(read_with_prompt $'Enter the WORDPRESS_USER_EMAIL' 'user@user.fr');
	WORDPRESS_ADMIN=$(read_with_prompt $'Enter the WORDPRESS_ADMIN name' 'admin');
	WORDPRESS_ADMIN_EMAIL=$(read_with_prompt $'Enter the WORDPRESS_ADMIN_EMAIL' 'admin@admin.fr');
	WORDPRESS_SITE_NAME=$(read_with_prompt $'Enter the WORDPRESS_SITE_NAME' 'cloud-1.com');
	WORDPRESS_APP_IMAGE=$(read_with_prompt $'Enter the WORDPRESS_APP_IMAGE' 'wordpress:6-php8.3-fpm-alpine');
	WORDPRESS_APP_IMAGE_WPCLI=$(read_with_prompt $'Enter the WORDPRESS_APP_IMAGE_WPCLI' 'wordpress:cli-php8.3');
	########### PHPADMINER #####
	PHPADMINER_APP_IMAGE=$(read_with_prompt $'Enter the PHPADMINER_APP_IMAGE' 'phpmyadmin:5');
	########### ANSIBLE #####
	ANSIBLE_VM_NAME=$(read_with_prompt $'Enter the ANSIBLE_VM_NAME' 'cloud1');
	SSH_USER=$(read_with_prompt $'Enter the SSH_USER' 'cloud1');
	VM_NUMBER=$(read_with_prompt $'Enter the VM_NUMBER' '4');
	
	VM_NUMBER="${1:-}";
	if ! [[ "$VM_NUMBER" =~ ^[0-9]+$ ]] || (( VM_NUMBER < 1 || VM_NUMBER > 10 )); then
		VM_NUMBER=3
	fi

	ANSIBLE_PATH_TO_SSH_KEY="";
	if [ -f "$HOME/.ssh/id_ed25519.pub" ]; then
    	ANSIBLE_PATH_TO_SSH_KEY="$HOME/.ssh/id_ed25519.pub";
	elif [ -f "$HOME/.ssh/id_rsa.pub" ]; then
		ANSIBLE_PATH_TO_SSH_KEY="$HOME/.ssh/id_rsa.pub";
	else
		print_error "SSH public key not found."
		exit 1
	fi
	
	write_env_kv Secrets/.env MARIADB_DATABASE=${MARIADB_DATABASE} MARIADB_USER=${MARIADB_USER} MARIADB_APP_IMAGE=${MARIADB_APP_IMAGE} \
		NGINX_APP_IMAGE=${NGINX_APP_IMAGE} \
		WORDPRESS_USER=${WORDPRESS_USER} WORDPRESS_USER_EMAIL=${WORDPRESS_USER_EMAIL} \
		WORDPRESS_ADMIN=${WORDPRESS_ADMIN} WORDPRESS_ADMIN_EMAIL=${WORDPRESS_ADMIN_EMAIL} \
		WORDPRESS_APP_IMAGE=${WORDPRESS_APP_IMAGE} WORDPRESS_APP_IMAGE_WPCLI=${WORDPRESS_APP_IMAGE_WPCLI} \
		PHPADMINER_APP_IMAGE=${PHPADMINER_APP_IMAGE} \
		VM_NUMBER=${VM_NUMBER} \
		ANSIBLE_PATH_TO_SSH_KEY=${ANSIBLE_PATH_TO_SSH_KEY} ANSIBLE_VM_NAME=${ANSIBLE_VM_NAME} SSH_USER=${SSH_USER}
}


launch_init_vault() {
	VAULT_MARIADB_PASSWORD=$(read_password $'Enter the VAULT_MARIADB_PASSWORD');
	VAULT_MARIADB_ROOT_PASSWORD=$(read_password $'Enter the VAULT_MARIADB_ROOT_PASSWORD');
	VAULT_WORDPRESS_ADMIN_PASSWORD=$(read_password $'Enter the VAULT_WORDPRESS_ADMIN_PASSWORD');
	VAULT_WORDPRESS_USER_PASSWORD=$(read_password $'Enter the VAULT_WORDPRESS_USER_PASSWORD');
	VAULT_DUCKDNS_TOKEN=$(read_password $'Enter the VAULT_DUCKDNS_TOKEN');

	if [ -f "Secrets/vault.yml" ]; then
		rm -rf Secrets/vault.yml;
	fi

	write_yaml_kv Secrets/vault.yml "vault_mariadb_password: ${VAULT_MARIADB_PASSWORD}" "vault_mariadb_root_password: ${VAULT_MARIADB_ROOT_PASSWORD}" \
		"vault_wordpress_admin_password: ${VAULT_WORDPRESS_ADMIN_PASSWORD}" "vault_wordpress_user_password: ${VAULT_WORDPRESS_USER_PASSWORD}" \
		"vault_duckdns_token: ${VAULT_DUCKDNS_TOKEN}"
	
	ansible-vault encrypt Secrets/vault.yml;
}