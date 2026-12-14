# --- Dépendances : nom, commande à tester, fonction d'installation, obligatoire (1) ou non (0)
install_gum() {
	command -v brew >/dev/null 2>&1 || return 1
	NONINTERACTIVE=1 brew install gum
}

DEP_NAMES=(gum terraform gcloud multipass ansible)
DEP_CHECKS=(gum terraform gcloud multipass ansible)
DEP_INSTALLERS=(install_gum install_terraform install_gcloud_cli install_multipass install_ansible)
DEP_REQUIRED=(0 1 1 1 1)
export LOGO=$(cat <<'EOF'
                          
      ▄███▄           ███
  ▄██▄█████▄▄          ██ 
 ▄████████████▄ ████   ██
███████████████        ██ 
 ▀███████████▀        ████
EOF
)

PALETTE=(196 202 208 214 220 190 154 118 82 46 48 51 45 39 33 27 21 57 93 129 165 201)
BAR_W=30
FRAME=0
FIRST=1

_draw_frame() {   # $1 = image, $2 = pourcentage, $3 = message
	local frame=$1 pct=$2 msg=$3
	local r=0 k line color filled empty bar_full='' bar_empty='' pad_bar pad_msg

	while IFS= read -r line; do
		color=${PALETTE[$(( (frame + r * 2) % ${#PALETTE[@]} ))]}
		printf '\033[2K%*s\033[38;5;%dm%s\033[0m\n' "$PAD_LOGO" '' "$color" "$line"
		r=$(( r + 1 ))
	done <<< "$LOGO"

	printf '\033[2K\n'

	filled=$(( pct * BAR_W / 100 )); empty=$(( BAR_W - filled ))
	for (( k = 0; k < filled; k++ )); do bar_full+='█'; done
	for (( k = 0; k < empty;  k++ )); do bar_empty+='░'; done

	pad_bar=$(( (COLS - BAR_W - 7) / 2 )); [ "$pad_bar" -lt 0 ] && pad_bar=0
	color=${PALETTE[$(( frame % ${#PALETTE[@]} ))]}
	printf '\033[2K%*s\033[38;5;%dm[%s\033[2m%s\033[22m] %3d%%\033[0m\n' \
		"$pad_bar" '' "$color" "$bar_full" "$bar_empty" "$pct"

	pad_msg=$(( (COLS - ${#msg}) / 2 )); [ "$pad_msg" -lt 0 ] && pad_msg=0
	printf '\033[2K%*s\033[2m%s\033[0m\n' "$pad_msg" '' "$msg"
}

_render() {
	if [ "$FIRST" = 0 ]; then printf '\033[%dA' "$BLOCK_H"; fi
	FIRST=0
	FRAME=$(( FRAME + 1 ))
	_draw_frame "$FRAME" "$@"
}

_fail() {   # $1 = message
	printf '\033[?25h\n\n'
	printf "\e[0;1;31mError:\e[0m %s\n" "$1"
	print_info "Détails : $LOG_FILE"
	tail -n 15 "$LOG_FILE" >&2
	exit 1
}

run_intro_install() {
	local total=${#DEP_NAMES[@]} i k line pid start end pct msg ok top missing=0
	LOG_FILE=$(mktemp)

	# Sans terminal : pas d'animation, on installe simplement
	if [ ! -t 1 ]; then
		for (( i = 0; i < total; i++ )); do
			command -v "${DEP_CHECKS[i]}" >/dev/null 2>&1 && continue
			"${DEP_INSTALLERS[i]}" || [ "${DEP_REQUIRED[i]}" = 0 ] || exit 1
		done
		return 0
	fi

	for (( i = 0; i < total; i++ )); do
		command -v "${DEP_CHECKS[i]}" >/dev/null 2>&1 || missing=$(( missing + 1 ))
	done
	if [ "$missing" -gt 0 ] && [ "$(uname)" = "Linux" ]; then
		print_info "Des dépendances manquent : le mot de passe utilisateur sera demandé pour les installer."
		sudo -v || { print_error "sudo indisponible."; exit 1; }
	fi

	COLS=$(tput cols); local rows; rows=$(tput lines)
	local n; n=$(printf '%s\n' "$LOGO" | wc -l | tr -d ' ')
	BLOCK_H=$(( n + 3 ))
	local logo_w=0
	while IFS= read -r line; do
		[ "${#line}" -gt "$logo_w" ] && logo_w=${#line}
	done <<< "$LOGO"
	PAD_LOGO=$(( (COLS - logo_w) / 2 )); [ "$PAD_LOGO" -lt 0 ] && PAD_LOGO=0
	top=$(( (rows - BLOCK_H) / 2 ));     [ "$top" -lt 0 ] && top=0

	trap 'printf "\033[?25h"' EXIT INT TERM
	clear
	printf '\033[?25l'
	for (( k = 0; k < top; k++ )); do printf '\n'; done

	pct=0
	_render 0 "Démarrage..."
	sleep 0.3

	for (( i = 0; i < total; i++ )); do
		start=$(( i * 100 / total )); end=$(( (i + 1) * 100 / total ))
		pct=$start

		if command -v "${DEP_CHECKS[i]}" >/dev/null 2>&1; then
			msg="${DEP_NAMES[i]} : déjà installé"
		else
			msg="Installation de ${DEP_NAMES[i]}..."
			( "${DEP_INSTALLERS[i]}" ) >>"$LOG_FILE" 2>&1 </dev/null &
			pid=$!

			while kill -0 "$pid" 2>/dev/null; do
				if (( FRAME % 6 == 0 && pct < end - 1 )); then pct=$(( pct + 1 )); fi
				_render "$pct" "$msg"
				sleep 0.08
			done

			if wait "$pid" && command -v "${DEP_CHECKS[i]}" >/dev/null 2>&1; then
				msg="${DEP_NAMES[i]} : installé"
			elif [ "${DEP_REQUIRED[i]}" = 1 ]; then
				_fail "Échec de l'installation de ${DEP_NAMES[i]}."
			else
				msg="${DEP_NAMES[i]} : ignoré (optionnel)"
			fi
		fi

		# remplit la barre jusqu'à la fin de l'étape
		while [ "$pct" -lt "$end" ]; do
			pct=$(( pct + 1 ))
			_render "$pct" "$msg"
			sleep 0.02
		done
	done

	_render 100 "Prêt"
	sleep 0.5

	# efface la barre et le message, puis lance la transition depuis la position du logo
	printf '\033[%d;1H\033[2K\033[%d;1H\033[2K' $(( top + n + 2 )) $(( top + n + 3 ))
	_outro_zoom $(( top + 1 )) $(( PAD_LOGO + 1 ))

	printf '\033[?25h'
	trap - EXIT INT TERM
	rm -f "$LOG_FILE"
}

_outro_zoom() {   # $1 = ligne de départ du logo, $2 = colonne de départ (1 = coin haut gauche)
	local top_row=$1 left_col=$2
	local ESC=$'\033'
	local rows line h=0 w=0 k s lim smax=200
	local -a src=() scales=() half=()

	rows=$(tput lines)

	# logo en tableau de lignes, complétées par des espaces pour former un rectangle
	while IFS= read -r line; do
		src[h]=$line
		h=$(( h + 1 ))
		if [ "${#line}" -gt "$w" ]; then w=${#line}; fi
	done <<< "$LOGO"
	for (( k = 0; k < h; k++ )); do
		line=${src[k]}
		while [ "${#line}" -lt "$w" ]; do line+=' '; done
		src[k]=$line
	done

	local x top bot
	for (( k = 0; k < h; k++ )); do
		line=${src[k]}; top=''; bot=''
		for (( x = 0; x < w; x++ )); do
			case ${line:x:1} in
				█) top+=1; bot+=1 ;;
				▄) top+=0; bot+=1 ;;
				▀) top+=1; bot+=0 ;;
				*) top+=0; bot+=0 ;;
			esac
		done
		half+=( "$top" "$bot" )
	done

	# échelle maximale : le logo agrandi doit tenir dans le terminal
	lim=$(( (rows - 2) * 100 / h )); if [ "$lim" -lt "$smax" ]; then smax=$lim; fi
	lim=$(( (COLS - 2) * 100 / w )); if [ "$lim" -lt "$smax" ]; then smax=$lim; fi
	if [ "$smax" -lt 100 ]; then smax=100; fi

	# séquence des échelles (en %) : 100 -> smax -> 0
	for (( s = 100; s < smax; s += 8 )); do scales+=("$s"); done
	scales+=("$smax")
	local grow_n=${#scales[@]}
	for (( s = smax - 8; s > 0; s -= 8 )); do scales+=("$s"); done
	local total=${#scales[@]} shrink_n=$(( ${#scales[@]} - grow_n ))
	if [ "$shrink_n" -lt 1 ]; then shrink_n=1; fi

	# centre du logo d'origine, en demi-lignes / demi-colonnes
	local c2r=$(( 2 * top_row + h - 1 ))
	local c2c=$(( 2 * left_col + w - 1 ))

	local idx oh ow oy ox q a b k1 k2 m1 m2 c2 e ink cell row color start_row start_col buf r
	local H2=$(( 2 * h )) D
	local prev_top=0 prev_h=0

	for (( idx = 0; idx < total; idx++ )); do
		s=${scales[idx]}
		oh=$(( (h * s + 50) / 100 )); ow=$(( (w * s + 50) / 100 ))
		if [ "$oh" -lt 1 ] || [ "$ow" -lt 1 ]; then break; fi

		start_row=$(( (c2r - (oh - 1)) / 2 )); if [ "$start_row" -lt 1 ]; then start_row=1; fi
		start_col=$(( (c2c - (ow - 1)) / 2 )); if [ "$start_col" -lt 1 ]; then start_col=1; fi

		if [ "$idx" -lt "$grow_n" ]; then
			color=${PALETTE[$(( (idx * 2) % ${#PALETTE[@]} ))]}
		else
			color=$(( 255 - (idx - grow_n + 1) * 23 / shrink_n ))   # gris 255 -> 232
		fi

		# tout le dessin est construit dans un tampon, puis écrit en une seule fois
		buf=''
		for (( r = 0; r < prev_h; r++ )); do
			buf+="${ESC}[$(( prev_top + r ));1H${ESC}[2K"
		done
		D=$(( 2 * oh ))
		for (( oy = 0; oy < oh; oy++ )); do
			row=''
			for (( ox = 0; ox < ow; ox++ )); do
				c2=$(( ox * w )); e=$(( (ox + 1) * w ))
				m1=$(( (3 * c2 + e) / (4 * ow) )); [ "$m1" -ge "$w" ] && m1=$(( w - 1 ))
				m2=$(( (c2 + 3 * e) / (4 * ow) )); [ "$m2" -ge "$w" ] && m2=$(( w - 1 ))
				cell=''
				for (( q = 0; q < 2; q++ )); do
					a=$(( (2 * oy + q) * H2 )); b=$(( a + H2 ))
					k1=$(( (3 * a + b) / (4 * D) )); [ "$k1" -ge "$H2" ] && k1=$(( H2 - 1 ))
					k2=$(( (a + 3 * b) / (4 * D) )); [ "$k2" -ge "$H2" ] && k2=$(( H2 - 1 ))
					ink=$(( ${half[$k1]:$m1:1} + ${half[$k1]:$m2:1} + ${half[$k2]:$m1:1} + ${half[$k2]:$m2:1} ))
					cell+=$(( ink >= 2 ? 1 : 0 ))
				done
				case $cell in
					11) row+='█' ;;
					10) row+='▀' ;;
					01) row+='▄' ;;
					*)  row+=' ' ;;
				esac
			done
			buf+="${ESC}[$(( start_row + oy ));${start_col}H${ESC}[38;5;${color}m${row}${ESC}[0m"
		done
		printf '%s' "$buf"

		prev_top=$start_row; prev_h=$oh
		sleep 0.03
	done

	# efface la dernière image
	buf=''
	for (( r = 0; r < prev_h; r++ )); do
		buf+="${ESC}[$(( prev_top + r ));1H${ESC}[2K"
	done
	printf '%s%s[H' "$buf" "$ESC"
}