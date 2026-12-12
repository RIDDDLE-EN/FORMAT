#!/usr/bin/env bash

format_init_colors() {
    if (( FORMAT_COLOR == 1 )); then
        FORMAT_BOLD=$'\033[1m'
        FORMAT_RED=$'\033[1;31m'
        FORMAT_GREEN=$'\033[1;32m'
        FORMAT_CYAN=$'\033[1;34m'
        FORMAT_YELLOW=$'\033[1;33m'
        FORMAT_DIM=$'\033[2m'
        FORMAT_RESET=$'\033[0m'
    else
        FORMAT_BOLD=''
        FORMAT_RED=''
        FORMAT_GREEN=''
        FORMAT_CYAN=''
        FORMAT_YELLOW=''
        FORMAT_DIM=''
        FORMAT_RESET=''
    fi
}

format_error() {
    printf '%sformat:%s %s\n' "$FORMAT_RED" "$FORMAT_RESET" "$*" >&2
}

format_die() {
    format_error "$*"
    exit 1
}

format_trim_cr() {
    FORMAT_VALUE=${1%$'\r'}
}

format_count_lines() {
    local count
    count=$(wc -l < "$1") || return 1
    count=${count//[[:space:]]/}
    printf '%s\n' "${count:-0}"
}

format_version() {
    local version_file=${FORMAT_VERSION_FILE:-$FORMAT_ROOT/../../share/format/version}
    if [[ -r $version_file ]]; then
        IFS= read -r FORMAT_VERSION < "$version_file" || true
        [[ -n $FORMAT_VERSION ]] || FORMAT_VERSION=0.0.0-dev
    else
        FORMAT_VERSION=0.0.0-dev
    fi
}
