#!/usr/bin/env bash

format_append_field() {
    local name=$1
    local pattern=$2
    local declaration_line=$3

    [[ -n $pattern ]] ||
        format_die "empty regular expression at $FORMAT_REGEX_FILE:$declaration_line"

    if [[ -z $name ]]; then
        name="field_$((${#FORMAT_PATTERNS[@]} + 1))"
    fi

    if [[ -n ${FORMAT_SEEN_FIELD_NAMES[$name]+present} ]]; then
        format_die "duplicate field name '$name' at $FORMAT_REGEX_FILE:$declaration_line (first declared at line ${FORMAT_SEEN_FIELD_NAMES[$name]})"
    fi

    FORMAT_SEEN_FIELD_NAMES[$name]=$declaration_line
    FORMAT_NAMES+=("$name")
    FORMAT_PATTERNS+=("$pattern")
}

format_load_fields() {
    FORMAT_PATTERNS=()
    FORMAT_NAMES=()
    declare -gA FORMAT_SEEN_FIELD_NAMES=()

    local line line_number=0
    local name pattern content indentation indentation_length
    local pending_name='' pending_indent=-1 pending_line=0

    while IFS= read -r line || [[ -n $line ]]; do
        ((line_number += 1))
        format_trim_cr "$line"
        line=$FORMAT_VALUE

        [[ $line =~ ^[[:blank:]]*$ ]] && continue
        [[ $line =~ ^[[:blank:]]*# ]] && continue

        indentation=${line%%[![:blank:]]*}
        content=${line#"$indentation"}
        indentation_length=${#indentation}

        if [[ -n $pending_name ]]; then
            if ((indentation_length <= pending_indent)); then
                format_die "expected an indented regular expression for '$pending_name' declared at $FORMAT_REGEX_FILE:$pending_line"
            fi

            pattern=$content
            while [[ $pattern == *' ' || $pattern == *$'\t' ]]; do
                pattern=${pattern%?}
            done
            format_append_field "$pending_name" "$pattern" "$pending_line"
            pending_name=''
            pending_indent=-1
            pending_line=0
            continue
        fi

        if [[ $content =~ ^([A-Za-z_][A-Za-z0-9_-]*)[[:blank:]]*:[[:blank:]]*(.*)$ ]]; then
            name=${BASH_REMATCH[1]}
            pattern=${BASH_REMATCH[2]}
            while [[ $pattern == *' ' || $pattern == *$'\t' ]]; do
                pattern=${pattern%?}
            done

            if [[ -n $pattern ]]; then
                format_append_field "$name" "$pattern" "$line_number"
            else
                pending_name=$name
                pending_indent=$indentation_length
                pending_line=$line_number
            fi
            continue
        fi

        format_append_field '' "$line" "$line_number"
    done < "$FORMAT_REGEX_FILE"

    if [[ -n $pending_name ]]; then
        format_die "expected an indented regular expression for '$pending_name' declared at $FORMAT_REGEX_FILE:$pending_line"
    fi

    ((${#FORMAT_PATTERNS[@]} > 0)) ||
        format_die "no regular expressions found in $FORMAT_REGEX_FILE"
}

format_validate_field_pattern() {
    local pattern=$FORMAT_FIELD_PATTERN
    local without_escaped_percent=${pattern//%%/}

    # A field pattern must have exactly one integer conversion. Literal %% is OK.
    [[ $without_escaped_percent =~ ^([^%]|%0?[0-9]*d)*$ ]] ||
        format_die "invalid --fields pattern '$pattern' (use one %d or %0Nd conversion)"
    [[ $without_escaped_percent == *%* ]] ||
        format_die "--fields pattern '$pattern' must contain %d or %0Nd"
    local conversion_count=${without_escaped_percent//[^%]/}
    [[ ${#conversion_count} -eq 1 ]] ||
        format_die "--fields pattern '$pattern' must contain exactly one integer conversion"
}

format_build_field_paths() {
    FORMAT_FIELD_PATHS=()
    local index path
    if ((FORMAT_WRITE_FIELDS == 0)); then
        return 0
    fi

    if [[ -n $FORMAT_FIELD_PATTERN ]]; then
        format_validate_field_pattern
    fi

    declare -A seen_paths=()
    for ((index = 0; index < ${#FORMAT_PATTERNS[@]}; index++)); do
        if [[ -n $FORMAT_FIELD_PATTERN ]]; then
            printf -v path -- "$FORMAT_FIELD_PATTERN" "$((index + 1))"
        else
            path=${FORMAT_NAMES[index]}
        fi
        [[ -n $path ]] || format_die "--fields generated an empty filename for field $((index + 1))"
        [[ $path != "$FORMAT_INPUT" && $path != "$FORMAT_REGEX_FILE" && $path != "$FORMAT_OUTPUT" ]] ||
            format_die "field output path conflicts with another input/output: $path"
        [[ -z ${seen_paths[$path]+yes} ]] ||
            format_die "--fields pattern generates the same path more than once: $path"
        seen_paths[$path]=1
        FORMAT_FIELD_PATHS+=("$path")
    done
}

format_extract_fields() {
    local index pattern name destination status count
    FORMAT_FIELD_FILES=()
    FORMAT_FIELD_COUNTS=()

    for ((index = 0; index < ${#FORMAT_PATTERNS[@]}; index++)); do
        pattern=${FORMAT_PATTERNS[index]}
        name=${FORMAT_NAMES[index]}
        destination=$FORMAT_TMP_DIR/field_$((index + 1))

        if grep -E -- "$pattern" "$FORMAT_INPUT" > "$destination"; then
            status=0
        else
            status=$?
        fi
        ((status <= 1)) || format_die "invalid regular expression for '$name' (grep exit $status): $pattern"

        count=$(format_count_lines "$destination") || format_die "could not count matches for '$name'"
        FORMAT_FIELD_FILES+=("$destination")
        FORMAT_FIELD_COUNTS+=("$count")

        if ((count == 0)); then
            if ((FORMAT_IGNORE == 0)); then
                format_die "field '$name' matched no input lines; check its expression or use --ignore to continue"
            fi
            printf 'format: warning: field %s matched no input lines\n' "$name" >&2
        fi
    done
}

format_check_field_counts() {
    ((FORMAT_IGNORE == 1)) && return 0

    local first=${FORMAT_FIELD_COUNTS[0]}
    local mismatch_found=0 index
    for ((index = 1; index < ${#FORMAT_FIELD_COUNTS[@]}; index++)); do
        if ((FORMAT_FIELD_COUNTS[index] != first)); then
            mismatch_found=1
            break
        fi
    done
    ((mismatch_found == 0)) && return 0

    format_error 'FIELD MISMATCH: every regex field must match the same number of lines.'
    for ((index = 0; index < ${#FORMAT_FIELD_COUNTS[@]}; index++)); do
        printf '  %-20s %s\n' "${FORMAT_NAMES[index]}" "${FORMAT_FIELD_COUNTS[index]}" >&2
    done
    format_error 'Use --ignore to continue with shorter/longer fields padded by paste.'
    return 1
}

format_write_field_files() {
    ((FORMAT_WRITE_FIELDS == 1)) || return 0

    local index destination parent
    for ((index = 0; index < ${#FORMAT_FIELD_FILES[@]}; index++)); do
        destination=${FORMAT_FIELD_PATHS[index]}
        parent=$(dirname -- "$destination")
        [[ -d $parent ]] || mkdir -p -- "$parent" || format_die "cannot create directory: $parent"
        if ((FORMAT_APPEND == 1)); then
            cat -- "${FORMAT_FIELD_FILES[index]}" >> "$destination" || format_die "cannot append to $destination"
        else
            cat -- "${FORMAT_FIELD_FILES[index]}" > "$destination" || format_die "cannot write $destination"
        fi
        chmod 644 -- "$destination" || format_die "cannot set permissions on $destination"
    done
}
