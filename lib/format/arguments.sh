#!/usr/bin/env bash

format_usage() {
	printf "\n%sformat%s - Arrange lines from a mixed file into regex-defined fields.\n\n" "$GREEN" "$RESET"

	printf "%sUSAGE:%s\n" "$BOLD" "$RESET"

	printf "  %sformat%s [%sOPTIONS%s] %sINPUT-FILE REGEX-FILE%s\n\n"\
		"$CYAN" "$RESET" "$YELLOW" "$RESET" "$GREEN" "$RESET"

	printf "%sOPTIONS:%s\n" "$BOLD" "$RESET"

	printf "  %s-h, --help%s               Show this %sHELP%s and exit.\n"\
		"$YELLOW" "$RESET" "$BOLD" "$RESET"

	printf "  %s-V, --version%s            Show the installed %sVERSION%s.\n"\
		"$YELLOW" "$RESET" "$BOLD" "$RESET"

	printf "  %s-i, --ignore%s             Allow fields to contain different number of lines.\n"\
		"$YELLOW" "$RESET"

	printf "  %s-o, --output FILE%s        Write the table to %sFILE%s (default: %soutput.tsv%s).\n"\
		"$YELLOW" "$RESET" "$BOLD" "$RESET" "$CYAN" "$RESET"

	printf "  %s    --output=1%s           Write the table to %sSTDOUT%s.\n"\
		"$YELLOW" "$RESET" "$CYAN" "$RESET"

	printf "  %s-a, --append%s             %sAPPEND%s to the table output instead of replacing it.\n" \
		"$YELLOW" "$RESET" "$BOLD" "$RESET"

	printf "  %s-s, --serial%s             Put each field on its own line, joining its values with tabs.\n"\
		"$YELLOW" "$RESET"

	printf "                              (the behavior of %spaste --serial%s).\n" \
		"$CYAN" "$RESET"

	printf "  %s-S, --show-fields%s        Add field names as table headers.\n" "$YELLOW" "$RESET"

	printf "  %s-C, --nocolor%s            Disable ANSI %sCOLORS%s in stdout mode.\n\n"\
		"$YELLOW" "$RESET" "$BOLD" "$RESET"

	printf "%sREGEX-FILE FORMAT:%s\n" "$BOLD" "$RESET"
	printf "  One extended regular experession per field.\n"
	printf "  Blank lines and lines begining with %s#%s are ignored.\n" "$YELLOW" "$RESET"
	printf "  A shebang is safe at the top of the file. shebang is %s#!/usr/bin/env format%s.\n" \
		"$GREEN" "$RESET"
	printf "  Name a field inline with '%sname%s: %sREGEX%s', or put its indented regex below:\n" \
		"$CYAN" "$RESET" "$MAGENTA" "$RESET"
	printf "  %sExample:%s\n" "$BOLD" "$RESET"
	printf "    %s#!/usr/bin/env format%s\n" "$GREEN" "$RESET"
	printf "    %sdistro%s: %s^(Debian|Fedora|Ubuntu)$%s\n" "$CYAN" "$RESET" "$MAGENTA" "$RESET"
	printf "    %sversion%s: \n" "$CYAN" "$RESET"
	printf "      %s^[0-9]+(\.[0-9]+)?$%s\n" "$MAGENTA" "$RESET"
	printf "    %sdate%s:   %s^[0-9]{4}-[0-9{2}-[0-9]{2}%s\n\n" "$CYAN" "$RESET" "$MAGENTA" "$RESET"
	printf "  Field names must be unique. Unnamed expressions are labeled %sfield_1,%s etc\n\n"\
		"$YELLOW" "$RESET"

	printf "%sEXAMPLES:%s\n" "$BOLD" "$RESET"
	printf "  %sformat -iao out.tsv input.txt regex.re%s\n" "$CYAN" "$RESET"
	printf "  %sformat --ignore --show-fields --append --output=1 input.txt regex.re%s\n\n" "$CYAN" "$RESET"

	printf "%sNOTES%s\n" "$BOLD" "$RESET"
	printf "  Every expression must match at least one input line unless %s--ignore%s is used.\n"\
		"$YELLOW" "$RESET"
	printf "  Without %s--ignore%s, all fields must contain the same number of matching lines.\n"\
		"$YELLOW" "$RESET"
	printf "  Fields are matched independently; matches keep their original input order.\n"
}

format_parse_arguments() {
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
            -h|--help)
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
                FORMAT_FIELD_PATTERN=''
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
                            if [[ $option == o ]]; then
                                if [[ -n $attached ]]; then
                                    FORMAT_OUTPUT=$attached
                                else
                                    (($# >= 1)) || format_die '-o requires a value'
                                    FORMAT_OUTPUT=$1
                                    shift
                                fi
                            else
                                FORMAT_WRITE_FIELDS=1
                                FORMAT_FIELD_PATTERN=$attached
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

    [[ -r $FORMAT_INPUT && -f $FORMAT_INPUT ]] || format_die "input file is not a readable regular file: $FORMAT_INPUT"
    [[ -r $FORMAT_REGEX_FILE && -f $FORMAT_REGEX_FILE ]] || format_die "regex file is not a readable regular file: $FORMAT_REGEX_FILE"
    [[ $FORMAT_OUTPUT != '' ]] || format_die 'output path cannot be empty'
    if [[ $FORMAT_OUTPUT != 1 && ( $FORMAT_OUTPUT == "$FORMAT_INPUT" || $FORMAT_OUTPUT == "$FORMAT_REGEX_FILE" ) ]]; then
        format_die 'output file must not be the input file or regex file'
    fi

    format_init_colors
}
