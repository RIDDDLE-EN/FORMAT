if exists("b:current_syntax")
	finish
endif

syntax match formatreComment /^\s*#.*$/ contains=@Spell
syntax match formatreShebang /\%1l^#!.*$/
syntax match formatreAnchor /[\^$]/
syntax match formatreAlternantion /|/
syntax match formatreGroup /\\\@<!(\|\\\@<!)/
syntax match formatreQuantifier /\\\@<![*+?]/
syntax match formatreQuantifier /\\\@<!{\d\+\%(,\d*\)\?}/
syntax match formatreEscape /\\[^1-9]/
syntax match formatreBackref /\\[1-9]/
syntax match formatrePosixClass /\[:\(alumn\}alpha\|ascii\|blank\|cntr\|digit\|graph\|lower\|print\|punct\|space\|upper\|word\|xdigit\):\]/ contained
syntax region formatreCharClass start=/\\\@<!\[\^\?/ skip=/\\\]/ end=/\]/ contains=formatrePosixClass,formatreEscape,formatreRange
syntax match formatreRange /[a-zA-Z0-9]-[a-zA-Z0-9]/ contained
syntax match formatreDot /\\\@<!\./

highlight default link formatreShebang 		PreProc
highlight default link formatreComment 		Comment
highlight default link formatreAnchor		Keyword
highlight default link formatreAlternation	Operator
highlight default link formatreGroup		Delimiter
highlight default link formatreQuantifier	Number
highlight default link formatreEscape		SpecialChar
highlight default link formatreBackref		Identifier
highlight default link formatrePosixClass	Type
highlight default link formatreCharClass	String
highlight default link formatreRange		Constant
highlight default link formatreDot		Special

let b:current_syntax = "formatre"
