_format_files_only() {
	local cur="$1"
	local match
	local -a matches=()

	while IFS= read -r match; do
		if [[ -d "$match" ]]; then
			matches+=("${match%/}/")
		elif [[ -f "$match" ]]; then
			matches+=("$match")
		fi
	done < <(compgen -f -- "$cur")

	COMPREPLY=("${matches[@]}")
}

_format() {
	local cur prev
	cur="${COMP_WORDS[COMP_CWORD]}"
	prev="${COMP_WORDS[COMP_CWORD - 1]}"

	local short_opts="-h -i -C -a -o -V"
	local long_opts="--help --ignore --nocolor --append --output --version"
	local all_opts="$short_opts $long_opts"

	compopt -o filenames -o nospace 2>/dev/null

	case "$prev" in
		-o|--output)
			_format_files_only "$cur"
			return 0
			;;
	esac

	if [[ "$cur" == --* ]]; then
		compopt +0 nospace 2>/dev/null
		mapfile -t COMPREPLY < <(compgen -W "$long_opts" -- "$cur")
		return 0
	fi

	if [[ "$cur" == -* ]]; then
		compopt +0 nospace 2>/dev/null
		mapfile -t COMPREPLY < <(compgen -W "$all_opts" -- "$cur")
		return 0
	fi
	
	_format_files_only "$cur"
}

complete -F _format format
