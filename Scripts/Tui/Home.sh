#!/bin/bash

set -e

render_home() {
	local cols logo_block logo_box menu_box home rendered line i color n
	local -a lines=() pre=()
	cols=$(tput cols)

	[ -t 1 ] && pre=(env CLICOLOR_FORCE=1)
	logo_block=$("${pre[@]}" gum style --width 28 --align left --foreground "#ffb300" "$LOGO")

	logo_box=$("${pre[@]}" gum style \
		--border double --border-foreground "#0062d0" \
		--align center --padding "1 2" --margin "1 1" \
		"$logo_block")

	menu_box=$("${pre[@]}" gum style \
		--border double --border-foreground "#0062d0" \
		--foreground "#ffb300" \
		--align center --width 32 --padding "3 2" --margin "1 1" \
		"HOME")

	home=$("${pre[@]}" gum join --horizontal --align center "$logo_box" "$menu_box")

	rendered=$("${pre[@]}" gum style \
		--foreground "#ffb300" --border-foreground "#0062d0" \
		--width "$cols" --align center "$home")

	# Sans terminal : panneau seul, sans séquences ANSI
	if [ ! -t 1 ]; then
		printf '%s\n' "$rendered"
		return
	fi

	trap 'printf "\033[?25h"; trap - RETURN INT TERM' RETURN
	trap 'printf "\033[?25h"; trap - RETURN INT TERM; kill -INT $$' INT
	trap 'printf "\033[?25h"; trap - RETURN INT TERM; kill -TERM $$' TERM
	printf '\033[?25l'

	while IFS= read -r line; do lines+=("$line"); done <<< "$rendered"
	n=${#lines[@]}

	# Révélation : le panneau se construit ligne par ligne
	for (( i = 0; i < n; i++ )); do
		printf '%s\n' "${lines[i]}"
		sleep 0.02
	done

	# Shimmer : les couleurs défilent (comme l'intro) puis reviennent au bleu
	for color in "#00b0ff" "#00e6c0" "#37e65e" "#c0e600" "#ffb300" "#ff6d00"; do
		printf '\033[%dA' "$n"
		gum style --foreground "$color" --border-foreground "$color" \
			--width "$cols" --align center "$home"
		sleep 0.06
	done

	# Frame finale : le panneau bleu d'origine reste affiché
	printf '\033[%dA' "$n"
	printf '%s\n' "$rendered"

	printf '\033[?25h'
	trap - RETURN INT TERM
}

# Titre de section : mini-panneau centré, même palette que HOME.
# gum retire ses couleurs hors terminal ($(…) = pipe) : même parade que render_home.
render_header() {
	local cols box
	local -a pre=()
	[ -t 1 ] && pre=(env CLICOLOR_FORCE=1)
	cols=${COLUMNS:-$(tput cols 2>/dev/null || echo 80)}
	box=$("${pre[@]}" gum style \
		--border double --border-foreground "#0062d0" \
		--foreground "#ffb300" \
		--align center --padding "0 4" --margin "1 0" \
		"$1")
	# enveloppe invisible : centre le panneau sur la largeur du terminal
	printf '%s\n' "$("${pre[@]}" gum style --width "$cols" --align center "$box")"
}

# Bandeau de section centré pour regrouper visuellement les étapes d'un formulaire.
render_section() {
	local title="$1" subtitle="${2:-}" cols w pad label
	local -a pre=()
	[ -t 1 ] && pre=(env CLICOLOR_FORCE=1)
	cols=${COLUMNS:-$(tput cols 2>/dev/null || echo 80)}
	w=$(( cols - 6 ))
	if [ "$w" -lt 36 ]; then w=36; fi
	if [ "$w" -gt 68 ]; then w=68; fi
	pad=$(( (cols - w) / 2 ))
	if [ "$pad" -lt 0 ]; then pad=0; fi
	if [ -n "$subtitle" ]; then
		label="◆  ${title}  ·  ${subtitle}"
	else
		label="◆  ${title}"
	fi
	printf '\n'
	"${pre[@]}" gum style \
		--foreground "#4dd0e1" --bold \
		--border normal --border-foreground "#0062d0" \
		--width "$w" --padding "0 2" --margin "0 0 0 $pad" \
		"$label"
}
