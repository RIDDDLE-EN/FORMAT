#!/usr/bin/env bash

format_assemble_table() {
    local index
    : > "$FORMAT_TMP_DIR/table.tsv"

    if ((FORMAT_SERIAL == 1)); then
        for ((index = 0; index < ${#FORMAT_FIELD_FILES[@]}; index++)); do
            if ((FORMAT_SHOW_FIELDS == 1)); then
                printf '%s\n' "${FORMAT_NAMES[index]}" >> "$FORMAT_TMP_DIR/table.tsv"
            fi
            paste -s -- "${FORMAT_FIELD_FILES[index]}" >> "$FORMAT_TMP_DIR/table.tsv"
        done
        return 0
    fi

    if ((FORMAT_SHOW_FIELDS == 1)); then
        local first=1
        for name in "${FORMAT_NAMES[@]}"; do
            ((first == 1)) || printf '\t' >> "$FORMAT_TMP_DIR/table.tsv"
            printf '%s' "$name" >> "$FORMAT_TMP_DIR/table.tsv"
            first=0
        done
        printf '\n' >> "$FORMAT_TMP_DIR/table.tsv"
    fi

    paste -- "${FORMAT_FIELD_FILES[@]}" >> "$FORMAT_TMP_DIR/table.tsv" ||
        format_die 'could not combine extracted fields'
}

format_render_aligned() {
    local source_file=$1 show_line_numbers=$2 use_colors=$3 header_mode=$4
    local awk_status

    awk -F '\t' -v number_lines="$show_line_numbers" -v colors="$use_colors" -v headers="$header_mode" \
        -v dim="$FORMAT_DIM" -v reset="$FORMAT_RESET" \
        -v cyan=$'\033[1;34m' -v green=$'\033[1;32m' \
        -v yellow=$'\033[1;33m' -v magenta=$'\033[1;35m' '
        FNR == NR {
            if (NF > columns) columns = NF
            for (i = 1; i <= NF; i++) {
                value = $i
                if (length(value) > width[i]) width[i] = length(value)
            }
            next
        }
        {
            is_header = (headers == 1 && FNR == 1) || (headers == 2 && FNR % 2 == 1)
            if (number_lines && !is_header) {
                display_line++
                if (colors) printf "%s%6d%s  ", dim, display_line, reset
                else printf "%6d  ", display_line
            }
            for (i = 1; i <= columns; i++) {
                value = (i <= NF ? $i : "")
                shown = value
                empty = (i <= NF && shown == "")
                if (empty && number_lines) shown = "."
                padding = width[i] - length(shown)
                if (padding < 0) padding = 0
                if (i > 1) printf "  "
                if (colors) {
                    if (empty && number_lines) printf "%s%s%s%*s", dim, shown, reset, padding, ""
                    else {
                        color = (i % 4 == 1 ? cyan : i % 4 == 2 ? green : i % 4 == 3 ? yellow : magenta)
                        printf "%s%s%s%*s", color, shown, reset, padding, ""
                    }
                } else printf "%s%*s", shown, padding, ""
            }
            printf "\n"
        }
    ' "$source_file" "$source_file"
    awk_status=$?
    return "$awk_status"
}

format_write_table() {
    local rendered=$FORMAT_TMP_DIR/rendered.txt
    local show_lines=0 use_colors=0 header_mode=0
    if ((FORMAT_SHOW_FIELDS == 1)); then
        header_mode=1
        ((FORMAT_SERIAL == 1)) && header_mode=2
    fi

    if [[ $FORMAT_OUTPUT == 1 ]]; then
        show_lines=1
        ((FORMAT_COLOR == 1)) && use_colors=1
        format_render_aligned "$FORMAT_TMP_DIR/table.tsv" "$show_lines" "$use_colors" "$header_mode" ||
            format_die 'could not render output'
        return 0
    fi

    [[ $FORMAT_OUTPUT != "$FORMAT_INPUT" && $FORMAT_OUTPUT != "$FORMAT_REGEX_FILE" ]] ||
        format_die 'output path must not overwrite an input file'
    format_render_aligned "$FORMAT_TMP_DIR/table.tsv" "$show_lines" "$use_colors" "$header_mode" > "$rendered" ||
        format_die 'could not render output'

    local parent
    parent=$(dirname -- "$FORMAT_OUTPUT")
    [[ -d $parent ]] || mkdir -p -- "$parent" || format_die "cannot create output directory: $parent"
    if ((FORMAT_APPEND == 1)); then
        cat -- "$rendered" >> "$FORMAT_OUTPUT" || format_die "cannot append to $FORMAT_OUTPUT"
    else
        cat -- "$rendered" > "$FORMAT_OUTPUT" || format_die "cannot write $FORMAT_OUTPUT"
    fi
    chmod 644 -- "$FORMAT_OUTPUT" || format_die "cannot set permissions on $FORMAT_OUTPUT"
}

format_main() {
    format_init_colors
    format_parse_arguments "$@"

    FORMAT_TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/format.XXXXXXXX") || format_die 'could not create temporary directory'
    trap 'rm -rf -- "$FORMAT_TMP_DIR"' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM

    format_load_fields
    format_build_field_paths
    format_extract_fields
    format_check_field_counts || exit 1
    format_assemble_table
    format_write_field_files
    format_write_table
}
