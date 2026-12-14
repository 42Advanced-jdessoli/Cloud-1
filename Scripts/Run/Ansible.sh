#!/bin/bash

set -e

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

# first IPv4 of a Multipass VM (using JSON format, less annoying to deal with than the column order of the CSV format)
multipass_ip() {
	multipass info "$1" --format json | python3 -c "import json, sys; print(json.load(sys.stdin)['info']['$1']['ipv4'][0])"
}

# write Ansible/inventory/hosts.yml for local path
# write all.vars, create local group, add one entry per VM (from local-1 to local-<VM_NUMBER>)
set_local_ansible() {
	local inventory='./Ansible/inventory/hosts.yml'
	local limite vm ip

	printf 'all:\n  vars:\n%s\n' "$(ansible_vars)" > "$inventory";
	printf '  children:\n    local:\n      hosts:\n' >> "$inventory";

	limite=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "2");
	for (( i=1; i<=limite; i++ )); do
		vm="local-$i"   # same names as launch_multipass
		ip=$(multipass_ip "$vm")
		cat <<EOV >> "$inventory"
        ${vm}:
          ansible_host: ${ip}
          domain: ${ip}.nip.io
          pma_domain: pma.${ip}.nip.io
EOV
	done
	print_done "Inventory written to ${inventory}";
}

# same logic as above, but for cloud path.
# WARNING : currently not working, it's just a basis, it will be done when we'll go for the cloud path
set_cloud_ansible() {
	printf 'all:\n  vars:\n%s' "$(ansible_vars)" > './Ansible/inventory/hosts.yml';
	printf '\n  children:\n    cloud:\n      hosts:\n%s' "$HOSTS" >> './Ansible/inventory/hosts.yml';

	envsubst < './Ansible/inventory/hosts.yml' > './Ansible/inventory/hosts.yml';
}
