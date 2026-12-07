#!/bin/bash

set -e

install_multipass() {
	if command -v multipass >/dev/null 2>&1; then
		print_info "Multipass is already install";
	else 
		sudo snap install multipass

		print_info "Multipass is install";
	fi
}

destroy_multipass() {
	if command -v multipass >/dev/null 2>&1; then
		multipass delete --all
		multipass purge
	fi
}

uninstall_multipass() {
	if command -v multipass >/dev/null 2>&1; then
		sudo snap remove multipass
		print_info "Multipass is uninstall";
	else 
		print_info "Multipass is not install";
	fi
}