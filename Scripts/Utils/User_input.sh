#!/bin/bash

set -e

_ui_cols() {
	echo "${COLUMNS:-$(tput cols 2>/dev/null || echo 80)}"
}

# $1 = largeur du bloc : marge gauche pour centrer sur le terminal
center_pad() {
	local cols pad
	cols=$(_ui_cols)
	pad=$(( (cols - $1) / 2 ))
	if [ "$pad" -lt 0 ]; then pad=0; fi
	echo "$pad"
}

# Calcule une largeur de bloc bornée pour éviter tout retour à la ligne parasite.
_ui_block_width() {
	local min_w="$1" content_w="$2" cols w max_w floor_w
	cols=$(_ui_cols)
	w="$min_w"
	if [ "$content_w" -gt "$w" ]; then w="$content_w"; fi
	max_w=$(( cols - 4 ))
	if [ "$max_w" -gt 74 ]; then max_w=74; fi
	floor_w=30
	if [ "$cols" -lt "$floor_w" ]; then floor_w="$cols"; fi
	if [ "$max_w" -lt "$floor_w" ]; then max_w="$floor_w"; fi
	if [ "$w" -gt "$max_w" ]; then w="$max_w"; fi
	echo "$w"
}

_ui_style_out() {
	if [ -t 1 ]; then
		CLICOLOR_FORCE=1 gum style "$@"
	else
		gum style "$@"
	fi
}

_ui_style_err() {
	if [ -t 2 ]; then
		CLICOLOR_FORCE=1 gum style "$@" >&2
	else
		gum style "$@" >&2
	fi
}

_ui_summary_err() {
	local pad="$1" label="$2" val="$3" tag="${4:-}"
	local s_check s_label s_val s_tag summary
	s_check=$(CLICOLOR_FORCE=1 gum style --foreground "#66bb6a" --bold "✓")
	s_label=$(CLICOLOR_FORCE=1 gum style --foreground "#90a4ae" "${label} :")
	s_val=$(CLICOLOR_FORCE=1 gum style --foreground "#4dd0e1" --bold "$val")
	if [ -n "$tag" ]; then
		s_tag=$(CLICOLOR_FORCE=1 gum style --foreground "#90a4ae" --faint "$tag")
		summary=$(CLICOLOR_FORCE=1 gum join --horizontal "$s_check" " " "$s_label" " " "$s_val" " " "$s_tag")
	else
		summary=$(CLICOLOR_FORCE=1 gum join --horizontal "$s_check" " " "$s_label" " " "$s_val")
	fi
	CLICOLOR_FORCE=1 gum style --padding "0 0 0 $pad" "$summary" >&2
}

_ui_prompt_card_err() {
	local w="$1" pad="$2" title="$3" hint="$4"
	local title_line hint_line card
	title_line=$(CLICOLOR_FORCE=1 gum style --foreground "#ffb300" --bold "▸ $title")
	hint_line=$(CLICOLOR_FORCE=1 gum style --foreground "#90a4ae" "$hint")
	card=$(CLICOLOR_FORCE=1 gum style \
		--border rounded --border-foreground "#0062d0" \
		--width "$w" --padding "0 2" --margin "1 0 0 $pad" \
		"${title_line}"$'\n'"${hint_line}")
	printf '%s\n' "$card" >&2
	printf '%s\n' "$card" | wc -l | tr -d ' '
}

# $1 prend un arg qui est le print
print_error() {
	if ! command -v gum >/dev/null 2>&1; then
		printf '\e[0;1;31mError:\e[0m %s\n' "$1"
		exit 1
	fi
	_ui_style_out \
		--border rounded --border-foreground "#ff5252" \
		--foreground "#ff5252" --bold \
		--padding "0 2" --margin "1 0" \
		"✖  Error: $1" || true
	exit 1
}

# $1 prend un arg qui est le print
print_warning() {
	if ! command -v gum >/dev/null 2>&1; then
		printf '\e[0;1;33mWarning:\e[0m %s\n' "$1"
		return 0
	fi
	_ui_style_out \
		--border rounded --border-foreground "#ffd54f" \
		--foreground "#ffd54f" --bold \
		--padding "0 2" \
		"⚠  Warning: $1"
}

# $1 prend un arg qui est le print
print_done() {
	if ! command -v gum >/dev/null 2>&1; then
		printf '\e[0;1;32mDone:\e[0m %s\n' "$1"
		return 0
	fi
	_ui_style_out \
		--foreground "#66bb6a" --bold \
		--padding "0 1" \
		"✓  Done: $1"
}

# $1 prend un arg qui est le print
print_info() {
	if ! command -v gum >/dev/null 2>&1; then
		printf '\e[0;1;36mInfo:\e[0m %s\n' "$1"
		return 0
	fi
	local w pad
	w=$(_ui_block_width 56 68)
	pad=$(center_pad "$w")
	_ui_style_out \
		--border rounded --border-foreground "#4dd0e1" \
		--foreground "#4dd0e1" \
		--padding "0 2" --margin "0 0 1 $pad" --width "$w" \
		"ℹ  $1"
}

# la $1 est le message et le $2 est une proposition (vide -> la proposition)
read_with_prompt() {
	local question="$1" default_val="${2:-}" content_w w pad hint card_lines=0 val result tag=""
	if [ $(( ${#question} + 6 )) -gt $(( ${#default_val} + 22 )) ]; then
		content_w=$(( ${#question} + 6 ))
	else
		content_w=$(( ${#default_val} + 22 ))
	fi
	w=$(_ui_block_width 56 "$content_w")
	pad=$(center_pad "$w")

	if [ -t 2 ]; then
		if [ -n "$default_val" ]; then
			hint="Default: ${default_val}  ·  Press Enter to keep"
		else
			hint="Press Enter to confirm"
		fi
		card_lines=$(_ui_prompt_card_err "$w" "$pad" "$question" "$hint")
	fi

	val=$(gum input \
		--header "" \
		--prompt "❯ " --prompt.foreground "#ffb300" \
		--cursor.foreground "#0062d0" \
		--placeholder "$default_val" --placeholder.foreground "#90a4ae" \
		--width "$w" --padding "0 0 0 $pad" || true)

	result="${val:-$default_val}"

	if [ -t 2 ]; then
		if [ "$card_lines" -gt 0 ]; then
			printf '\033[%dA\033[J' "$card_lines" >&2
		fi
		if [ -z "$val" ] && [ -n "$default_val" ]; then
			tag="(default)"
		fi
		_ui_summary_err "$pad" "$question" "$result" "$tag"
	fi

	printf '%s\n' "$result"
}

# permet de lire le mot de passe et de générer un password si le champ est vide (sauf mode "optional")
read_password() {
	local question="$1" mode="${2:-auto}" w pad card_lines=0 val RANDOM_PASS="" hint placeholder tag display_val
	if [ "$mode" = "optional" ]; then
		hint="Leave empty to skip"
		placeholder="Optional (leave empty to skip)"
	else
		RANDOM_PASS=$(openssl rand -base64 128 | tr -dc 'A-Za-z0-9' | head -c 64)
		hint="Leave empty to auto-generate (64 chars)"
		placeholder="Auto-generated if empty"
	fi
	w=$(_ui_block_width 56 $(( ${#question} + 6 )))
	pad=$(center_pad "$w")

	if [ -t 2 ]; then
		card_lines=$(_ui_prompt_card_err "$w" "$pad" "$question" "$hint")
	fi

	val=$(gum input \
		--password \
		--header "" \
		--prompt "🔒 " --prompt.foreground "#ffb300" \
		--cursor.foreground "#0062d0" \
		--placeholder "$placeholder" --placeholder.foreground "#90a4ae" \
		--width "$w" --padding "0 0 0 $pad" || true)

	if [ -t 2 ]; then
		if [ "$card_lines" -gt 0 ]; then
			printf '\033[%dA\033[J' "$card_lines" >&2
		fi
		if [ -z "$val" ] && [ "$mode" = "optional" ]; then
			display_val="—"
			tag="(skipped)"
		elif [ -z "$val" ]; then
			display_val="••••••••"
			tag="(auto-generated)"
		else
			display_val="••••••••"
			tag="(custom)"
		fi
		_ui_summary_err "$pad" "$question" "$display_val" "$tag"
	fi

	if [ "$mode" = "optional" ]; then
		printf '%s\n' "$val"
	else
		printf '%s\n' "${val:-$RANDOM_PASS}"
	fi
}

# attend une validation
confirm() {
	local question="$1" w pad
	w=$(_ui_block_width 44 $(( ${#question} + 4 )))
	pad=$(center_pad "$w")
	if ! gum confirm "$question" \
		--default=false \
		--affirmative "Yes" --negative "No" \
		--prompt.foreground "#ffb300" \
		--selected.background "#0062d0" --selected.foreground "#ffffff" \
		--unselected.background "#263238" --unselected.foreground "#b0bec5" \
		--show-help --padding "1 0 0 $pad"; then
		_ui_style_err --foreground "#90a4ae" --faint --padding "0 0 0 $pad" "Cancelled."
		exit 0
	fi
}

# $1 est le message et $2 est la priorité du Y/N
read_yes_no() {
	local question="$1" default="${2:-}" d="false" w pad ans="n" label="No"
	if [ "$default" = "y" ] || [ "$default" = "Y" ]; then d="true"; fi
	w=$(_ui_block_width 44 $(( ${#question} + 4 )))
	pad=$(center_pad "$w")
	if gum confirm "$question" \
		--default="$d" \
		--affirmative "Yes" --negative "No" \
		--prompt.foreground "#ffb300" \
		--selected.background "#0062d0" --selected.foreground "#ffffff" \
		--unselected.background "#263238" --unselected.foreground "#b0bec5" \
		--show-help --padding "1 0 0 $pad" >/dev/null; then
		ans="y"
		label="Yes"
	fi
	if [ -t 2 ]; then
		_ui_summary_err "$pad" "$question" "$label"
	fi
	printf '%s\n' "$ans"
}

# $1 est le message et après les autres $ sont la liste des choix
choose_one() {
	local prompt="$1" sel bw len opt pad
	shift
	bw=$(( ${#prompt} + 4 ))
	for opt in "$@"; do
		len=$(( ${#opt} + 4 ))
		if [ "$len" -gt "$bw" ]; then bw="$len"; fi
	done
	bw=$(_ui_block_width 40 "$bw")
	pad=$(center_pad "$bw")
	sel=$(gum choose \
		--header "▸ $prompt" --header.foreground "#ffb300" \
		--cursor "❯ " --cursor.foreground "#ffb300" \
		--selected.foreground "#4dd0e1" \
		--item.foreground "#eceff1" \
		--show-help --padding "1 0 0 $pad" "$@") || sel=""
	[ -n "$sel" ] || exit 130
	printf '%s\n' "$sel"
}