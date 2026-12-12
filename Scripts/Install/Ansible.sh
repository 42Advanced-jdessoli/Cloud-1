#!/bin/bash

set -e

install_ansible() {
	if command -v ansible >/dev/null 2>&1; then
		print_info "Ansible is already install";
		if command -v python >dev/null 2>&1; then
			print_info "Python is already install";
		else
			sudo apt install python3 python3-venv python3-pip python-is-python3
		fi
	else 
		if command -v python >dev/null 2>&1; then
			print_info "Python is already install";
		else
			sudo apt install python3 python3-venv python3-pip python-is-python3
		fi
		pip install ansible

		print_info "Ansible is install";
	fi
}

uninstall_ansible() {
 	if command -v ansible >/dev/null 2>&1; then
		pip uninstall ansible
		print_info "ansible is uninstall";
	else 
		print_info "ansible is not install";
	fi
}