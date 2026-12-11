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
			_filedir 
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
	
	_filedir 
}

complete -F _format format
