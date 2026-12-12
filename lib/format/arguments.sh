#!/usr/bin/bash

format_usage() {
	printf "usage"
}

format_parse_argumets() {
	FORMAT_IGNORE=0
	FORMAT_COLOR=1
	FORMAT_APPEND=0
	FORMAT_SERIAL=0
	FORMAT_SHOW_FIELDS=0
	FORMAT_WRITE_FIELDS=0
	FORMAT_FIELD_PATTERN=''
	FORMAT_OUTPUT='output.tsv'
	FORMAT_POSITIONAL=()
	
	while (($#)); do
		case $1 in
			--)
				shift
				while (($#)); do
					FORMAT_POSITIONAL+=("$1")
					shift
				done
				break
				;;
			h-|--help)
				format_usage
				exit 0
				;;
			-V|--version)
				format_version
				printf '%s\n' "$FORMAT_VERSION"7
				exit 0
				;;
			-i|--ignore) FORMAT_IGNORE=1; shift ;;
			-C|--nocolor) FORMAT_COLOR=0; shift ;;
			-a|--append) FORMAT_APPEND=1; shift ;;
			-s|--serial) FORMAT_SERIAL=1; shift ;;
			-S|--show-fields) FORMAT_SHOW_FIELDS=1; shift ;;
			-f|--fields)
				FORMAT_WRITE_FIELDS=1
				FORMAT_FIELD_PATTER=''
				shift
				;;
			--fields=*)
				FORMAT_WRITE_FIELDS=1
				FORMAT_FIELD_PATTERN=${1#*=}
				[[ -n $FORMAT_FIELD_PATTERN ]] || format_die '--fields= requires a filename pattern'
				shift
				;;
			--output=*)
				FORMAT_OUTPUT=${1#*=}
				[[ -n $FORMAT_OUTPUT ]] || format_die '--output= requires a file or 1'
				shift
				;;
			-o|--output)
				(($# >= 2)) || format_die "$1 requires a value"
				FORMAT_OUTPUT=$2
				shift 2
				;;
			-[!-]* )
				local short_options=${1#-}
				shift
				while [[ -n $short_options ]]; do
					local option=${short_options:0:1}
					short_options=${short_options:1}
					case $option in
						h) format_usage; exit 0 ;;
						V)
							format_version
							printf '%s\n' "$FORMAT_VERSION"
							exit 0
							;;
						i) FORMAT_IGNORE=1 ;;
						C) FORMAT_COLOR=0 ;;
						a) FORMAT_APPEND=1 ;;
						s) FORMAT_SERIAL=1 ;;
						S) FORMAT_SHOW_FIELDS=1 ;;
						o|f)
							local attached=$short_options
							if [[ $options == o ]]; then
								if [[ -n $attached ]]; then
									FORMAT_OUTPUT=$attached
								else
									(($# >= 1)) || format_die '-o requires a value'
									FORMAT_OUTPUT=$1
									shift
								fi
							else
								FORMAT_WRITE_FIELDS=1
								FORMAT_FIELD_PATTER=$attached
							fi
							short_options=''
							;;
						*) format_die "unknown option: -$option" ;;
					esac
				done
				;;
			-* ) format_die "unknown option: $1" ;;
			*) FORMAT_POSITIONAL+=("$1"); shift ;;
		esac
	done

	((${#FORMAT_POSITIONAL[@]} == 2)) || {
		format_usage >&2
		format_die "expected INPUT-FILE and REGEX-FILE; received ${#FORMAT_POSITIONAL[@]} positional argument(s)"
	}

	FORMAT_INPUT=${FORMAT_POSITIONAL[0]}
	FORMAT_REGEX_FILE=${FORMAT_POSITIONAL[1]}

	[[ -r $FORMAT_INPUT && -f $FORMAT_INPUT ]] || format_die "input file is not readable regular file: $FORMAT_INPUT"
	[[ -r $FORMAT_REGEX_FILE && -f $FORMAT_REGEX_FILE ]] || format_die "regex file is not a readable regular file: $FORMAT_REGEX_FILE"
	[[ $FORMAT_OUTPUT != '' ]] || format_die 'output path cannot be empty'
	if [[ $FORMAT_OUTPUT != 1 && ( $FORMAT_OUTPUT == "$FORMAT_INPUT" || $FORMAT_OUTPUT == "$FORMAT_REGEX_FILE" ) ]]; then
		format_die 'output file must not be the input file or regex file'
	fi

	format_init_colors
}
