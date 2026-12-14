#!/bin/bash

set -e

VARS=$(cat <<'EOF'
    ansible_user: cloud1              # SSH_USER (Secrets/.env), same on every VM
    wordpress_site_name: cloud-1      # WORDPRESS_SITE_NAME (Secrets/.env)
    wordpress_admin: admin            # WORDPRESS_ADMIN
    wordpress_user: user              # WORDPRESS_USER
EOF
)

set_local_ansible() {
	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3");
	ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "local");
	
	printf 'all:\n  vars:\n%s' "$VARS" > './Ansible/inventory/hosts.yml';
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
