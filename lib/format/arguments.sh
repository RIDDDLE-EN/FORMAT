#!/usr/bin/bash

format_usage() {
}

format_parse_argumets() {
	FORMAT_IGNORE=0
	FORMAT_COLOR=1
	FORMAT_APPEND=0
	FORMAT_SERIAL=0
	FORMAT_SHOW_FIELDS=0
	FORMAT_WRITE_FIELDS=0
	FORMAT_FIELD_PATTERN=''
	FORMAT_VERSION="@VERSION@"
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
				printf '%s\n' "$FORMAT_VERSION"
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
					local option=${short_optiona:0:1}
					short_options=${short_options:1}
					case $option in
						h) format_sage; exit 0 ;;
						V)
							format_version
							printf '%s\n' "$FORMAT_VERSION"
							exit 0
							;;
