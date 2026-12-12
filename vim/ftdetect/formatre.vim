" Vim Syntax file
" Language:		regex(re)
" Maintainer: 		Nyang'ada B. Ston <ridddle5050@gmail.com>
" Last Change:		@DATE@
" Version		@VERSION@
" URI			https://github.com/RIDDDLE-EN/FORMAT
"
augroup format_regex_ftdetect
	autocmd!
	autocmd BufRead,BufNewFile *.re setfiletype formatre
	autocmd BufRead,BufNewFile * if getline(1) =~# '^#!.*\<format\>\%($\|\s\)' | setfiletype formatre | endif
augroup END
