" Indentation for FORMAT named-field files.
" A field declaration (`name:`) owns the more-indented pattern lines below it.
if exists('b:did_indent')
    finish
endif
let b:did_indent = 1

setlocal indentexpr=FormatreIndent()
setlocal autoindent
setlocal indentkeys=0:,0#,!^F,o,O,*<Return>
setlocal nolisp

function! s:IsFieldDeclaration(line) abort
    return a:line =~# '^\s*[A-Za-z_][A-Za-z0-9_-]*[ \t]*:'
endfunction

function! FormatreIndent() abort
    let l:sw = shiftwidth()
    let l:current = getline(v:lnum)

    " A newly typed field declaration is a peer of the previous declaration.
    if s:IsFieldDeclaration(l:current)
        let l:n = v:lnum - 1
        while l:n >= 1
            let l:previous = getline(l:n)
            if s:IsFieldDeclaration(l:previous)
                return indent(l:n)
            endif
            let l:n -= 1
        endwhile
        return 0
    endif

    " For a continuation line, indent once below a declaration. Further
    " continuation lines retain the indentation of the previous nonblank line.
    let l:n = v:lnum - 1
    while l:n >= 1
        let l:previous = getline(l:n)
        if l:previous =~# '\S'
            if s:IsFieldDeclaration(l:previous)
                return indent(l:n) + l:sw
            endif
            return indent(l:n)
        endif
        let l:n -= 1
    endwhile
    return 0
endfunction

let b:undo_indent = 'setlocal indentexpr< indentkeys< lisp<'
