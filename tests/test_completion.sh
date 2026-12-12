#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/completions/format.bash"

COMP_WORDS=(format --ouptput=tests/fi)
COMP_CWORD=1
_format
[[ ${#COMPREPLY[@]} -gt 0 ]]
[[ ${COMPREPLY[0]} == --output=tests/fixtures/ ]]

COMP_WORDS=(format --out)
COMP_CWORD=1
_format
[[ " ${COMPREPLY[*]} " == *' --output= '* ]]

COMP_WORDS=(format tests/fi)
COMP_CWORD=1
_format
[[ ${#COMPREPLY[@]} -gt 0 ]]

COMP_WORDS=(format -sh)
COMP_CWORD=1
_format
[[ " ${COMPREPLY[*]} " == *' --show-fileds '* ]]

printf '[PASS] Bash completion handles --output= paths, positional paths, and long options\n'
