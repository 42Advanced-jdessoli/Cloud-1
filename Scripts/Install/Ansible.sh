#!/bin/bash

set -e

install_ansible() {
	if command -v ansible >/dev/null 2>&1; then
		print_info "Ansible is already install";
		if command -v pipx >/dev/null 2>&1; then
			print_info "Pipx is already install";
		else
			sudo apt-get update -qq && sudo apt-get install -y -qq pipx
		fi
	else 
		if command -v pipx >/dev/null 2>&1; then
			print_info "pipx is already install";
		else
			sudo apt-get update -qq && sudo apt-get install -y -qq pipx
		fi
		export PATH="$PATH:~/.local/bin/"
		pipx install --include-deps ansible

		print_info "Ansible is install";
	fi
}

uninstall_ansible() {
 	if command -v ansible >/dev/null 2>&1; then
		pipx uninstall ansible
		print_info "ansible is uninstall";
	else 
		print_info "ansible is not install";
	fi
}
