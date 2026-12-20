#!/bin/bash

set -e

install_multipass() {
	if command -v multipass >/dev/null 2>&1; then
		print_info "Multipass is already installed";
		return 0;
	fi

	if ! command -v snap >/dev/null 2>&1; then
		print_info "Installing snapd..."

		sudo apt-get update -qq
		sudo apt-get install -qq -y snapd || return 1
	else
		print_info "Snap is already installed"
	fi


	sudo systemctl enable --now snapd.socket || return 1
	export PATH="$PATH:/snap/bin"

	print_info "Installing Multipass..."

	sudo snap install multipass || return 1

	print_info "Multipass is installed"
}

destroy_multipass() {
	if command -v multipass >/dev/null 2>&1; then
		multipass delete --all;
		multipass purge;
	fi
}

uninstall_multipass() {
	if command -v multipass >/dev/null 2>&1; then
		sudo snap remove multipass;
		print_info "Multipass is uninstall";
	else 
		print_info "Multipass is not install";
	fi
}
