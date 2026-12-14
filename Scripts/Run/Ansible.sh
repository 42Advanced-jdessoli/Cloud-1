#!/bin/bash

set -e

set_local_ansible() {
	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3");
	ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "local");
	
	printf 'all:\n  vars:\n%s' "$(ansible_vars)" > './Ansible/inventory/hosts.yml';
	printf '\n  children:\n    local:\n      hosts:\n' >> './Ansible/inventory/hosts.yml';
	
	for (( i=1; i<=LIMITE; i++ )); do
		ANSIBLE_HOST=$(multipass info "$ANSIBLE_VM_NAME-$i" --format csv | tail -n 1 | cut -d',' -f5)
		cat <<EOV >> './Ansible/inventory/hosts.yml'
        $ANSIBLE_VM_NAME-$i:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${ANSIBLE_HOST}.nip.io
          pma_domain: pma.${ANSIBLE_HOST}.nip.io
EOV
	done

}

# YAML string: escape \ and " so any answer stays valid ("My site", quotes...)
yaml_str() {
	local s="${1//\\/\\\\}"
	printf '"%s"' "${s//\"/\\\"}"
}

# all.vars of the inventory, built from Secrets/.env when the function runs
ansible_vars() {
	cat <<EOV
    ansible_user: $(yaml_str "$(inventory_value SSH_USER cloud1)")
    wordpress_site_name: $(yaml_str "$(inventory_value WORDPRESS_SITE_NAME cloud-1)")
    wordpress_admin: $(yaml_str "$(inventory_value WORDPRESS_ADMIN admin)")
    wordpress_user: $(yaml_str "$(inventory_value WORDPRESS_USER user)")
    mariadb_database: $(yaml_str "$(inventory_value MARIADB_DATABASE wordpress)")
    mariadb_user: $(yaml_str "$(inventory_value MARIADB_USER wordpress)")
    app_image_mariadb: $(yaml_str "$(inventory_value MARIADB_APP_IMAGE mariadb:11.4)")
    app_image_nginx: $(yaml_str "$(inventory_value NGINX_APP_IMAGE nginx:1.27-alpine)")
    app_image_wordpress: $(yaml_str "$(inventory_value WORDPRESS_APP_IMAGE wordpress:6-php8.3-fpm-alpine)")
    app_image_wpcli: $(yaml_str "$(inventory_value WORDPRESS_APP_IMAGE_WPCLI wordpress:cli-php8.3)")
    app_image_phpmyadmin: $(yaml_str "$(inventory_value PHPADMINER_APP_IMAGE phpmyadmin:5)")
EOV
}

# same logic as above, but for cloud path.
# WARNING : currently not working, it's just a basis, it will be done when we'll go for the cloud path
set_cloud_ansible() {
	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3")
	ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "local")
	IPS_JSON=$(terraform -chdir=./Terraform output -json instance_ips)

	printf 'all:\n  vars:\n%s' "$VARS" > './Ansible/inventory/hosts.yml'
	printf '\n  children:\n    cloud:\n      hosts:\n' >> './Ansible/inventory/hosts.yml'

	while IFS=$'\t' read -r VM ANSIBLE_HOST; do
		render_section "DuckDNS · ${VM}" "IP: ${ANSIBLE_HOST} · https://www.duckdns.org/"
		DUCKDNS_TOKEN=$(read_with_prompt "DuckDNS token for WordPress (${VM})" 'null');
		if [[ "$DUCKDNS_TOKEN" != "null" && -n "$DUCKDNS_TOKEN" ]]; then
			curl -s "https://www.duckdns.org/update?domains=${VM}&token=${DUCKDNS_TOKEN}&ip=${ANSIBLE_HOST}"
			curl -s "https://www.duckdns.org/update?domains=pma-${VM}&token=${DUCKDNS_TOKEN}&ip=${ANSIBLE_HOST}"
			cat <<EOV >> './Ansible/inventory/hosts.yml'
        ${VM}:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${ANSIBLE_HOST}.duckdns.org
          pma_domain: pma-${ANSIBLE_HOST}.duckdns.org
EOV
		else
			cat <<EOV >> './Ansible/inventory/hosts.yml'
        ${VM}:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${ANSIBLE_HOST}.nip.io
          pma_domain: pma.${ANSIBLE_HOST}.nip.io
EOV
		fi
	done < <(printf '%s' "$IPS_JSON" | jq -r 'to_entries[] | "\(.key)\t\(.value)"')
}
