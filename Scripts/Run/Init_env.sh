#!/bin/bash

set -e

# previous answer (Secrets/.env), else the default from .env.template
env_default() {
	read_default_from_file "Secrets/.env" "$1" "$(read_default_from_file ".env.template" "$1" "")"
}

launch_init_env() {
	#### SSH ####
	SSH_USER=$(read_with_prompt $'Enter the SSH_USER' "$(env_default SSH_USER)");
	#### VM ####
	VM_NUMBER=$(read_with_prompt $'Enter the VM_NUMBER (1-5)' "$(env_default VM_NUMBER)");
	if ! [[ "$VM_NUMBER" =~ ^[0-9]+$ ]] || (( VM_NUMBER < 1 || VM_NUMBER > 5 )); then
		print_warning "VM_NUMBER must be between 1 and 5, using 2";
		VM_NUMBER=2
	fi
	#### MARIADB #####
	MARIADB_DATABASE=$(read_with_prompt $'Enter the MARIADB_DATABASE name' "$(env_default MARIADB_DATABASE)");
	MARIADB_USER=$(read_with_prompt $'Enter the MARIADB_USER name' "$(env_default MARIADB_USER)");
	########### WORDPRESS #####
	WORDPRESS_SITE_NAME=$(read_with_prompt $'Enter the WORDPRESS_SITE_NAME' "$(env_default WORDPRESS_SITE_NAME)");
	WORDPRESS_ADMIN=$(read_with_prompt $'Enter the WORDPRESS_ADMIN name' "$(env_default WORDPRESS_ADMIN)");
	WORDPRESS_USER=$(read_with_prompt $'Enter the WORDPRESS_USER name' "$(env_default WORDPRESS_USER)");

	# quoted: an answer may contain spaces ("My site")
	write_env_kv Secrets/.env "SSH_USER=${SSH_USER}" "VM_NUMBER=${VM_NUMBER}" \
		"MARIADB_DATABASE=${MARIADB_DATABASE}" "MARIADB_USER=${MARIADB_USER}" \
		"WORDPRESS_SITE_NAME=${WORDPRESS_SITE_NAME}" "WORDPRESS_ADMIN=${WORDPRESS_ADMIN}" "WORDPRESS_USER=${WORDPRESS_USER}"
}

launch_init_vault() {
	# changing the passwords of an already deployed database breaks WordPress: keep them by default
	if [ -f "Secrets/vault.yml" ] && [ "$(read_yes_no "Keep the existing secrets (Secrets/vault.yml)?" "y")" = "y" ]; then
		return 0;
	fi

	VAULT_MARIADB_PASSWORD=$(read_password $'Enter the VAULT_MARIADB_PASSWORD');
	VAULT_MARIADB_ROOT_PASSWORD=$(read_password $'Enter the VAULT_MARIADB_ROOT_PASSWORD');
	VAULT_WORDPRESS_ADMIN_PASSWORD=$(read_password $'Enter the VAULT_WORDPRESS_ADMIN_PASSWORD');
	VAULT_WORDPRESS_USER_PASSWORD=$(read_password $'Enter the VAULT_WORDPRESS_USER_PASSWORD');

	rm -f Secrets/vault.yml;

	# values quoted: a password with ':' '#' or spaces must stay a YAML string
	write_yaml_kv Secrets/vault.yml "vault_mariadb_password: \"${VAULT_MARIADB_PASSWORD}\"" "vault_mariadb_root_password: \"${VAULT_MARIADB_ROOT_PASSWORD}\"" \
		"vault_wordpress_admin_password: \"${VAULT_WORDPRESS_ADMIN_PASSWORD}\"" "vault_wordpress_user_password: \"${VAULT_WORDPRESS_USER_PASSWORD}\""
	chmod 600 Secrets/vault.yml

	# never leave the passwords in clear if encryption fails
	ansible-vault encrypt Secrets/vault.yml || { rm -f Secrets/vault.yml; print_error "Vault encryption failed, secrets removed."; }
}
