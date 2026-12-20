augroup format_regex_filetype
    autocmd!
    autocmd BufRead,BufNewFile *.re setfiletype formatre
    autocmd BufRead,BufNewFile * if getline(1) =~# '^#!.*\<format\>\%($\|\s\)' | setfiletype formatre | endif
augroup END
