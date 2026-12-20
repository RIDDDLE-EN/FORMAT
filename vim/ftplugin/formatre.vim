if exists('b:did_ftplugin')
    finish
endif
let b:did_ftplugin = 1

setlocal commentstring=#\ %s
setlocal noexpandtab
setlocal shiftwidth=4
setlocal tabstop=4
setlocal iskeyword+=-

" Duplicate declarations are syntax errors: mark every repeated field name.
" matchaddpos() keeps this independent from the regex syntax rules.
highlight default link formatreDuplicateName Error

function! s:FormatreHighlightDuplicateNames() abort
    for l:match_id in get(b:, 'formatre_duplicate_match_ids', [])
        silent! call matchdelete(l:match_id)
    endfor
    let b:formatre_duplicate_match_ids = []

    let l:positions_by_name = {}
    let l:line_number = 1
    for l:line in getline(1, '$')
        if l:line =~# '^\s*#' || l:line =~# '^\s*$'
            let l:line_number += 1
            continue
        endif

        let l:declaration = matchlist(l:line, '^\s*\([A-Za-z_][A-Za-z0-9_-]*\)[ \t]*:')
        if !empty(l:declaration)
            let l:name = l:declaration[1]
            let l:column = match(l:line, '^\s*\zs' . escape(l:name, '\') . '\ze[ \t]*:') + 1
            if !has_key(l:positions_by_name, l:name)
                let l:positions_by_name[l:name] = []
            endif
            call add(l:positions_by_name[l:name], [l:line_number, l:column, strlen(l:name)])
        endif
        let l:line_number += 1
    endfor

    for l:name in keys(l:positions_by_name)
        if len(l:positions_by_name[l:name]) > 1
            let l:match_id = matchaddpos('formatreDuplicateName', l:positions_by_name[l:name], 20)
            call add(b:formatre_duplicate_match_ids, l:match_id)
        endif
    endfor
endfunction

augroup formatre_duplicate_names
    autocmd! * <buffer>
    autocmd BufEnter,TextChanged,TextChangedI <buffer> call <SID>FormatreHighlightDuplicateNames()
augroup END

call s:FormatreHighlightDuplicateNames()
