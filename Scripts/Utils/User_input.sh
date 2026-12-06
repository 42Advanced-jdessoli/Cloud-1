#!/bin/bash

set -e

# $1 prend un arg qui est le print
print_error() { 
	 printf "\e[0;1;31mError:\e[0m %s\n" "$1";
	 exit 1;
}

# $1 prend un arg qui est le print
print_warning() {
	 printf "\e[0;1;33mWarning:\e[0m %s\n" "$1"
}

# $1 prend un arg qui est le print
print_done() {
	 printf "\e[0;1;32mDone:\e[0m %s\n" "$1"
}

# $1 prend un arg qui est le print
print_info() {
	printf "\e[0;1;36mInfo:\e[0m %s\n" "$1"
}

# Propose deux choix mais ne parse pas la sortie du user
read_with_prompt() {
	printf "\e[0;1m%s" "$1" >&2;

	if [ ! -z "$2" ]; then
		printf " [%s]" "$2" >&2;
	fi

	printf "\e[0m: " >&2;

	read -r
	echo "${REPLY:-$2}"
}

# permet de lire le mot de passe et de générer un password si le champ est vide
read_password() {
	RANDOM_PASS=$(openssl rand -base64 128 | tr -dc 'A-Za-z0-9' | head -c 64)
	printf "\e[0;1m%s [randomly generated]\e[0m: " "$1" >&2;
	read -r -s
	printf "\n" >&2;
	echo "${REPLY:-"$RANDOM_PASS"}"
}

# attend une validation du mot de passe
confirm() {
	printf "\e[0;1m%s\e[0m: " "$1";
	read -r -n 1;
	if [[ ! $REPLY =~ ^[Yy]$ ]]
    then
    	printf "\n\e[0;90mGiving up...\e[0m\n";
        exit 0
    fi
    printf '\n'
}

# $1 est le message et $2 est la priorité du Y/N
read_yes_no() {
	local default="$2"
	local prompt_default
	if [ "$default" = "y" ] || [ "$default" = "Y" ]; then
		prompt_default='Y/n'
	else
		prompt_default='y/N'
	fi
	while true; do
		printf "\e[0;1m%s [%s]\e[0m: " "$1" "$prompt_default" >&2
		read -r REPLY
		REPLY="${REPLY:-$default}"
		case "$REPLY" in
			y|Y|yes|YES|true) echo 'y'; return 0 ;;
			n|N|no|NO|false)  echo 'n'; return 0 ;;
			*) printf "\e[0;90mAnswer y or n.\e[0m\n" >&2 ;;
		esac
	done
}

# $1 est le message et après les autres $ sont la liste des choix
choose_one() {
	local prompt="$1"
	shift
	local options=("$@")
	local i=1
	printf "\e[0;1m%s\e[0m\n" "$prompt" >&2
	for opt in "${options[@]}"; do
		printf "\e[0;90m  [%d]\e[0m %s\n" "$i" "$opt" >&2
		i=$((i + 1))
	done
	local default="${options[0]}"
	while true; do
		printf "\e[0;1mChoice [1, default '%s']\e[0m: " "$default" >&2
		read -r REPLY
		if [ -z "$REPLY" ]; then
			echo "$default"
			return 0
		fi
		if [[ "$REPLY" =~ ^[0-9]+$ ]] && [ "$REPLY" -ge 1 ] && [ "$REPLY" -le "${#options[@]}" ]; then
			echo "${options[$((REPLY - 1))]}"
			return 0
		fi
		printf "\e[0;90mInvalid choice, pick between 1 and %d.\e[0m\n" "${#options[@]}" >&2
	done
}

# permet de lire une variable dans un fichier : $1 c'est le fichier, $2 c'est la variable, $3 c'est le retour d'erreur
read_default_from_file() {
	local file="$1"
	local key="$2"
	local fallback="$3"
	if [ -f "$file" ]; then
		local existing
		existing=$(grep -E "^${key}=" "$file" 2>/dev/null | tail -n1 | cut -d= -f2-)
		if [ -n "$existing" ]; then
			echo "$existing"
			return 0
		fi
	fi
	echo "$fallback"
}

#Il prend en paramètre $1 le nom du fichier et le path, et ensuite une liste KEY=VALUE
write_env_kv() {
	local file="$1"
	shift
	mkdir -p "$(dirname "$file")"
	[ -f "$file" ] || : > "$file"
	for kv in "$@"; do
		local key="${kv%%=*}"
		local value="${kv#*=}"
		if grep -qE "^${key}=" "$file"; then
			local escaped_value
			escaped_value=$(printf '%s' "$value" | sed -e 's/[\\&]/\\&/g' -e 's/[/]/\\&/g')
			sed -i -E "s|^${key}=.*|${key}=${escaped_value}|" "$file"
		else
			printf '%s=%s\n' "$key" "$value" >> "$file"
		fi
	done
}