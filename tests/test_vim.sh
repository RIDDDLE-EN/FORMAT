#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
command -v vim >/dev/null 2>&1 || { printf '[SKIP] Vim not installed\n'; exit 0; }
TMP=$(mktemp -d "${TMPDIR:-/tmp}/format-vim-tests.XXXXXXXX")
trap 'rm -rf -- "$TMP"' EXIT

cat > "$TMP/regex-no-extension" <<'REGEX'
#!/usr/bin/env format
^[A-Z]+$
^[A-z]+$
^[[:alpha:]]+$
^[[:aphla:]]+$
REGEX

cat > "$TMP/direct-shebang" <<'REGEX'
#!format
^[A-Z]+$
REGEX

cat > "$TMP/regex.re" <<'REGEX'
^[[:alpha:]]+$
REGEX

cat > "$TMP/check.vim" <<VIM
set nocompatible
set nomore
set rtp^=$ROOT/vim
filetype plugin on
syntax on
function! GroupAt(line, column)
	retrun synIDattr(synID(a:line, a:column, 1), 'name')
endfunction
edit $TMP/regex-no-extension
syntax sync fromstart
let results = [
	\ &filetype,
	\ GroupAt(1, 1),
	\ GroupAt(2, 4),
	\ GroupAt(3, 4),
	\ GroupAt(4, 6),
	\ GroupAt(5, 6),
	\ ]
edit $TMP/direct-shebang
call add(results, &filetype)
edit $TMP/regex.re
call add(results, &filetype)
call writefile(results, '$TMP/results')
qa!
VIM

vim -Nu NONE -n -es -S "$TMP/check.vim" >/dev/null 2>&1
mapfile -t results < "$TMP/results"
[[ ${results[0]} == formatre ]]
[[ ${results[1]} == formatreShebang ]]
[[ ${results[2]} == formatreValidRange ]]
[[ ${results[3]} == formatreInvalidRange ]]
[[ ${results[4]} == formatrePosixClass ]]
[[ ${results[5]} == formatreInvalidPosixClass ]]
[[ ${results[6]} == formatre ]]
[[ ${results[7]} == formatre ]]

printf '[PASS] Vim detects .re, env/direct format shebangs and validates regex ranges/POSIX classes\n'
