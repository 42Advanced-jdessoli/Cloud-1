#!/bin/bash

set -e

install_gum() {
	if command -v gum >/dev/null 2>&1; then
		print_info "Gum is already install"
		return 0
	fi

	if command -v apt-get >/dev/null 2>&1; then
		sudo apt-get update -qq && sudo apt-get install -y -qq ca-certificates curl gnupg
		sudo mkdir -p /etc/apt/keyrings
		if [ ! -f "/etc/apt/keyrings/charm.gpg" ]; then
			curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor --yes -o /etc/apt/keyrings/charm.gpg
			echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" | sudo tee /etc/apt/sources.list.d/charm.list > /dev/null
		fi
		sudo apt-get update -qq && sudo apt-get install -y -qq gum
		print_info "Gum is install"
	elif command -v brew >/dev/null 2>&1; then
		NONINTERACTIVE=1 brew install gum
		print_info "Gum is install"
	else
		return 1
	fi
}

uninstall_gum() {
	if command -v gum >/dev/null 2>&1; then
		if command -v dpkg >/dev/null 2>&1 && dpkg -s gum >/dev/null 2>&1; then
			sudo apt-get remove -y -qq gum
		elif command -v brew >/dev/null 2>&1; then
			NONINTERACTIVE=1 brew uninstall gum
		fi
		print_info "Gum is uninstall"
	else
		print_info "Gum is not install"
	fi
}
