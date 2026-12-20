set nocompatible
set nomore
let s:root = fnamemodify(expand('<sfile>:p'), ':h:h')
execute 'set rtp^=' . fnameescape(s:root . '/vim')
filetype plugin indent on
syntax on
new sample.re
setlocal shiftwidth=4 tabstop=4 noexpandtab
call setline(1, ['name:', '^[[:alpha:]]+$', '^[A-Z]+$', '    age:', '^[0-9]+$'])
normal! gg=G
if indent(2) != 4 || indent(3) != 4
    cquit 11
endif
if indent(4) != 0 || indent(5) != 4
    cquit 12
endif
qa!
