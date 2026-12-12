__format_complete_paths() {
	local current=$1 prefix=$2 candidate
	local -a matches=()

	while IFS= read -r candidate; do
		[[ -d $candidate ]] && candidate="${candidate%/}/"
		matches+=("${prefix}${candidate}")
	done < <(compgen -f -- "$current")

	COMPREPLY=("${matches[@]}")
}

_format() {
	local current previous
	current="${COMP_WORDS[COMP_CWORD]}"
	previous=""
	((COMP_CWORD >0)) && previous="${COMP_WORDS[COMP_CWORD - 1]}"

	local short_options="-h -i -C -a -o -f -s -S -V"
	local long_options="--help --ignore --nocolor --append --output --fields --fields= --serial --show-fields --version"
#	local all_opts="$short_opts $long_opts"

	compopt -o filenames 2>/dev/null || true

	case "$previous" in
		-o|--output)
			__format_complete_paths "$current" '' 
			return 0
			;;
	esac

	case "$current" in
		--output=*)
			__format_complete_paths "${current#*=}" '--output='
			return 0
			;;
		--*)
			compopt +o filenames 2>/dev/null || true
			mapfile -t COMPREPLY < <(compgen -W "$long_options" -- "$current")
			return 0
			;;
		-*)
			compopt +o filenames 2>/dev/null || true
			mapfile -t COMPREPLY < <(compgen -W "$short_options" -- "$current")
			return 0
			;;
	esac

	__format_complete_paths "$current" ''

}

complete -F _format format
