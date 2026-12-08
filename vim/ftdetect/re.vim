augroup format_re_ftdetect
	autocmd!
	autocmd BufRead,BufNewFile *.re setfiletype formatre
	autocmd BufRead,BufNewFile * if getline(1) =~# '^#!.*\<\(format\|re\)>' | setfiletype formatre | endif
augroup END
