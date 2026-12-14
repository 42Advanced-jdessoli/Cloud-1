#!/bin/bash

set -e

set_local_ansible() {
	local vm
	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3");
	ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "local");
	
	printf 'all:\n  vars:\n%s' "$(ansible_vars)" > './Ansible/inventory/hosts.yml';
	printf '\n  children:\n    local:\n      hosts:\n' >> './Ansible/inventory/hosts.yml';
	
	for (( i=1; i<=LIMITE; i++ )); do
		vm="${ANSIBLE_VM_NAME}-${i}"
		ANSIBLE_HOST=$(multipass info "$vm" --format json | jq -r --arg vm "$vm" '.info[$vm].ipv4[0] // empty')
		if [ -z "$ANSIBLE_HOST" ]; then
			print_error "Could not retrieve IPv4 for Multipass VM ${vm}."
		fi
		if [ -f "Secrets/known_hosts" ]; then
			ssh-keygen -f "Secrets/known_hosts" -R "${ANSIBLE_HOST}" >/dev/null 2>&1 || true
			rm -f "Secrets/known_hosts.old"
		fi
		cat <<EOV >> './Ansible/inventory/hosts.yml'
        ${vm}:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${ANSIBLE_HOST}.nip.io
          pma_domain: pma.${ANSIBLE_HOST}.nip.io
EOV
	done

}

# value from Secrets/.env (answers), else .env.template (defaults: images...)
inventory_value() {
	read_default_from_file "Secrets/.env" "$1" "$(read_default_from_file ".env.template" "$1" "$2")"
}

# YAML string: escape \ and " so any answer stays valid ("My site", quotes...)
yaml_str() {
	local s="${1//\\/\\\\}"
	printf '"%s"' "${s//\"/\\\"}"
}

# all.vars of the inventory, built from Secrets/.env when the function runs
ansible_vars() {
	local ssh_pub ssh_priv
	ssh_pub=$(read_default_from_file "Secrets/.env" "ANSIBLE_PATH_TO_SSH_KEY" "")
	ssh_priv="${ssh_pub%.pub}"
	cat <<EOV
    ansible_user: $(yaml_str "$(inventory_value SSH_USER cloud1)")
    wordpress_site_name: $(yaml_str "$(inventory_value WORDPRESS_SITE_NAME cloud-1)")
    wordpress_admin: $(yaml_str "$(inventory_value WORDPRESS_ADMIN admin)")
    wordpress_admin_email: $(yaml_str "$(inventory_value WORDPRESS_ADMIN_EMAIL admin@admin.fr)")
    wordpress_user: $(yaml_str "$(inventory_value WORDPRESS_USER user)")
    wordpress_user_email: $(yaml_str "$(inventory_value WORDPRESS_USER_EMAIL user@user.fr)")
    mariadb_database: $(yaml_str "$(inventory_value MARIADB_DATABASE wordpress)")
    mariadb_user: $(yaml_str "$(inventory_value MARIADB_USER wordpress)")
    app_image_mariadb: $(yaml_str "$(inventory_value MARIADB_APP_IMAGE mariadb:11.4)")
    app_image_nginx: $(yaml_str "$(inventory_value NGINX_APP_IMAGE nginx:1.27-alpine)")
    app_image_wordpress: $(yaml_str "$(inventory_value WORDPRESS_APP_IMAGE wordpress:6-php8.3-fpm-alpine)")
    app_image_wpcli: $(yaml_str "$(inventory_value WORDPRESS_APP_IMAGE_WPCLI wordpress:cli-php8.3)")
    app_image_phpmyadmin: $(yaml_str "$(inventory_value PHPADMINER_APP_IMAGE phpmyadmin:5)")
EOV
	if [ -n "$ssh_priv" ] && [ -f "$ssh_priv" ]; then
		printf '    ansible_ssh_private_key_file: %s\n' "$(yaml_str "$ssh_priv")"
	fi
}

# same logic as above, but for cloud path.
# WARNING : currently not working, it's just a basis, it will be done when we'll go for the cloud path
set_cloud_ansible() {
	IPS_JSON=$(terraform -chdir=./Terraform output -json instance_ips)

	DUCKDNS_DOMAINS_MSG="Create these subdomains on https://www.duckdns.org/:"
	while IFS=$'\t' read -r VM ANSIBLE_HOST; do
		DUCKDNS_DOMAINS_MSG+=$'\n'"  • ${VM}.duckdns.org  (WordPress → ${ANSIBLE_HOST})"
		DUCKDNS_DOMAINS_MSG+=$'\n'"  • pma-${VM}.duckdns.org  (phpMyAdmin → ${ANSIBLE_HOST})"
	done < <(printf '%s' "$IPS_JSON" | jq -r 'to_entries[] | "\(.key)\t\(.value)"')

	if [ "${VAULT_DUCKDNS_ASKED:-0}" = "1" ]; then
		DUCKDNS_TOKEN="${VAULT_DUCKDNS_TOKEN:-}"
		if [ -n "$DUCKDNS_TOKEN" ]; then
			render_section "DuckDNS" "Subdomains to create"
			print_info "$DUCKDNS_DOMAINS_MSG"
			if [ "$(read_yes_no "Have you created these subdomains on duckdns.org?" "y")" != "y" ]; then
				DUCKDNS_TOKEN=""
			fi
		fi
	else
		render_section "DuckDNS" "Subdomains to create"
		print_info "$DUCKDNS_DOMAINS_MSG"
		DUCKDNS_TOKEN=$(read_password "DuckDNS token (leave empty to use nip.io)" "optional")
	fi

	printf 'all:\n  vars:\n%s' "$(ansible_vars)" > './Ansible/inventory/hosts.yml'
	printf '\n  children:\n    cloud:\n      hosts:\n' >> './Ansible/inventory/hosts.yml'

	while IFS=$'\t' read -r -u 3 VM ANSIBLE_HOST; do
		if [ -f "Secrets/known_hosts" ]; then
			ssh-keygen -f "Secrets/known_hosts" -R "${ANSIBLE_HOST}" >/dev/null 2>&1 || true
			rm -f "Secrets/known_hosts.old"
		fi
		if [[ -n "$DUCKDNS_TOKEN" && "$DUCKDNS_TOKEN" != "null" ]]; then
			res_wp=$(curl -s "https://www.duckdns.org/update?domains=${VM}&token=${DUCKDNS_TOKEN}&ip=${ANSIBLE_HOST}")
			res_pma=$(curl -s "https://www.duckdns.org/update?domains=pma-${VM}&token=${DUCKDNS_TOKEN}&ip=${ANSIBLE_HOST}")
			if [ "$res_wp" = "OK" ] && [ "$res_pma" = "OK" ]; then
				print_done "DuckDNS updated for ${VM}.duckdns.org & pma-${VM}.duckdns.org"
			else
				print_warning "DuckDNS update returned: ${VM}=${res_wp}, pma-${VM}=${res_pma}"
			fi
			cat <<EOV >> './Ansible/inventory/hosts.yml'
        ${VM}:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${VM}.duckdns.org
          pma_domain: pma-${VM}.duckdns.org
EOV
		else
			cat <<EOV >> './Ansible/inventory/hosts.yml'
        ${VM}:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${ANSIBLE_HOST}.nip.io
          pma_domain: pma.${ANSIBLE_HOST}.nip.io
EOV
		fi
	done 3< <(printf '%s' "$IPS_JSON" | jq -r 'to_entries[] | "\(.key)\t\(.value)"')
}
