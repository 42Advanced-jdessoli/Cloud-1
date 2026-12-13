#!/bin/bash

set -e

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

# Prend en paramètre $1 le chemin du fichier, puis une liste "KEY: VALUE"
write_yaml_kv() {
	local file="$1"
	shift
	mkdir -p "$(dirname "$file")"
	[ -f "$file" ] || : > "$file"
	for kv in "$@"; do
		local key="${kv%%:*}"
		local value="${kv#*:}"
		# Supprime les espaces éventuels en début de valeur
		value="${value#"${value%%[![:space:]]*}"}"

		if grep -qE "^${key}:" "$file"; then
			local escaped_value
			# Échappe \, & et | (le délimiteur utilisé par sed)
			escaped_value=$(printf '%s' "$value" | sed -e 's/[\\&|]/\\&/g')
			sed -i -E "s|^${key}:.*|${key}: ${escaped_value}|" "$file"
		else
			printf '%s: %s\n' "$key" "$value" >> "$file"
		fi
	done
}
