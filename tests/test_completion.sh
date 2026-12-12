#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/completions/format.bash"

COMP_WORDS=(format --output=tests/di)
COMP_CWORD=1
_format
[[ ${#COMPREPLY[@]} -gt 0 ]]
[[ ${COMPREPLY[0]} == --output=tests/distros/ ]]

COMP_WORDS=(format --out)
COMP_CWORD=1
_format
[[ " ${COMPREPLY[*]} " == *' --output= '* ]]

COMP_WORDS=(format tests/di)
COMP_CWORD=1
_format
[[ ${#COMPREPLY[@]} -gt 0 ]]

COMP_WORDS=(format --sh)
COMP_CWORD=1
_format
[[ " ${COMPREPLY[*]} " == *' --show-fields '* ]]

printf '[PASS] Bash completion handles --output= paths, positional paths, and long options\n'
