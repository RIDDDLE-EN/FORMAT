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
^[[:aplha:]]+$
REGEX

cat > "$TMP/direct-shebang" <<'REGEX'
#!format
^[A-Z]+$
REGEX

cat > "$TMP/regex.re" <<'REGEX'
^[[:alpha:]]+$
REGEX

cat > "$TMP/named.re" <<'REGEX'
#!/usr/bin/env format
date:	^[0-9]{4}-[0-9]{2}-[0-9]{2}$
name:
    ^[[:alpha:]]+$
duplicate: ^first$
duplicate:
    ^second$
REGEX

cat > "$TMP/check.vim" <<VIM
set nocompatible
set nomore
set rtp^=$ROOT/vim
filetype plugin on
syntax on
function! GroupAt(line, column)
    return synIDattr(synID(a:line, a:column, 1), 'name')
endfunction
function! DuplicateLines()
    let l:lines = []
    for l:match in getmatches()
        if l:match.group ==# 'formatreDuplicateName'
            for l:key in ['pos1', 'pos2', 'pos3', 'pos4', 'pos5', 'pos6', 'pos7', 'pos8']
                if has_key(l:match, l:key) && !empty(l:match[l:key])
                    call add(l:lines, string(l:match[l:key][0]))
                endif
            endfor
        endif
    endfor
    return join(sort(l:lines, 'n'), ',')
endfunction
edit $TMP/regex-no-extension
syntax sync fromstart
let results = [
    \\ &filetype,
    \\ GroupAt(1, 1),
    \\ GroupAt(2, 4),
    \\ GroupAt(3, 4),
    \\ GroupAt(4, 6),
    \\ GroupAt(5, 6)
    \\ ]
edit $TMP/direct-shebang
call add(results, &filetype)
edit $TMP/regex.re
call add(results, &filetype)
edit $TMP/named.re
syntax sync fromstart
call add(results, &filetype)
call add(results, GroupAt(2, 1))
call add(results, GroupAt(2, 5))
call add(results, GroupAt(4, 5))
call add(results, GroupAt(2, 7))
call add(results, DuplicateLines())
call setline(6, 'unique: ^second$')
doautocmd TextChanged
call add(results, DuplicateLines())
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
[[ ${results[8]} == formatre ]]
[[ ${results[9]} == formatreFieldName ]]
[[ ${results[10]} == formatreFieldSeparator ]]
[[ ${results[11]} == formatreAnchor ]]
[[ ${results[12]} == formatreAnchor ]]
[[ ${results[13]} == '5,6' ]]
[[ -z ${results[14]} ]]

printf '[PASS] Vim detects regex files, highlights field names/patterns, flags duplicate names, and updates after edits\n'
