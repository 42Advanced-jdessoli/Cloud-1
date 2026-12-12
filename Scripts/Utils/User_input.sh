#!/bin/bash

set -e

# $1 prend un arg qui est le print
print_error() { 
	gum style --foreground "#ff5252" "Error: $1" || true;
	exit 1;
}

# $1 prend un arg qui est le print
print_warning() {
	printf "\e[0;1;33mWarning:\e[0m %s\n" "$1"
}

# $1 prend un arg qui est le print
print_done() {
	gum style --foreground "#66bb6a" "Done: $1"
}

# $1 prend un arg qui est le print
print_info() {
	gum style --foreground "#4dd0e1" "Info: $1"
}

# $1 = largeur du bloc : marge gauche pour centrer sur le terminal
center_pad() {
	local cols pad
	cols=${COLUMNS:-$(tput cols 2>/dev/null || echo 80)}
	pad=$(( (cols - $1) / 2 ))
	if [ "$pad" -lt 0 ]; then pad=0; fi
	echo "$pad"
}

# la $1 est le message et le $2 est une proposition (vide -> la proposition)
read_with_prompt() {
	local val pad
	pad=$(center_pad $(( ${#1} > 40 ? ${#1} : 40 )))
	val=$(gum input --header "$1" --placeholder "${2:-}" --width 40 --padding "0 0 0 $pad" || true)
	echo "${val:-"$2"}"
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
	local default="$2" d="false" pad
	if [ "$default" = "y" ] || [ "$default" = "Y" ]; then d="true"; fi
	pad=$(center_pad $(( ${#1} > 8 ? ${#1} : 8 )))
	gum confirm "$1" --default="$d" --padding "0 0 0 $pad" >/dev/null && echo 'y' || echo 'n'
}

# $1 est le message et après les autres $ sont la liste des choix
choose_one() {
	local prompt="$1" sel bw len opt pad
	shift
	bw=1
	for opt in "$@"; do
		len=${#opt}
		if [ "$len" -gt "$bw" ]; then bw=$len; fi
	done
	bw=$((bw + 2))
	pad=$(center_pad "$bw")
	sel=$(gum choose --header "$prompt" --padding "0 0 0 $pad" "$@") || sel=""
	[ -n "$sel" ] || exit 130
	echo "$sel"
}