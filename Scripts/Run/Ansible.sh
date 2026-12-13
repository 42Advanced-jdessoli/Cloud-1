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
	printf 'all:\n  vars:\n%s' "$VARS" > './Ansible/inventory/hosts.yml';

	LIMITE=$(read_default_from_file "Secrets/.env" "VM_NUMBER" "3");
	printf '\n  children:\n    local:\n      hosts:\n' >> './Ansible/inventory/hosts.yml';
	
	for (( i=1; i<=LIMITE; i++ )); do
		ANSIBLE_VM_NAME=$(read_default_from_file "Secrets/.env" "ANSIBLE_VM_NAME" "local");
		ANSIBLE_HOST=$(multipass info "$ANSIBLE_VM_NAME-$i" --format csv | tail -n 1 | cut -d',' -f3)
		cat <<EOV >> './Ansible/inventory/hosts.yml'
        $ANSIBLE_VM_NAME-$i:
          ansible_host: ${ANSIBLE_HOST}
          domain: ${ANSIBLE_DOMAIN}..nip.io
          pma_domain: pma.${ANSIBLE_PMA_DOMAIN}.nip.io
EOV
	done

}

set_cloud_ansible() {
	printf 'all:\n  vars:\n%s' "$VARS" > './Ansible/inventory/hosts.yml';
	printf '\n  children:\n    cloud:\n      hosts:\n%s' "$HOSTS" >> './Ansible/inventory/hosts.yml';

	envsubst < './Ansible/inventory/hosts.yml' > './Ansible/inventory/hosts.yml';
}