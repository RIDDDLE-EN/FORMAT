if exists("b:current_syntax")
	finish
endif

syntax clear

syntax match formatreComment /^\s*#.*$/ contains=@Spell
syntax match formatreShebang /\%1l^#!.*$/
syntax match formatreAnchor /[\^$]/
syntax match formatreAlternation /\\\@<!|/
syntax match formatreQuantifier /\\\@<![*+?]/
syntax match formatreQuantifier /\\\@<!{\d\+\%(,\d*\)\?}/
syntax match formatreEscape /\\[^1-9]/
syntax match formatreBackref /\\[1-9]/
syntax match formatrePosixClass /\[:\(alnum\}alpha\|ascii\|blank\|cntr\|digit\|graph\|lower\|print\|punct\|space\|upper\|word\|xdigit\):\]/ contained
syntax match formatBadPosix /\[:[^]]*:\]/ contained
syntax region formatBracketGroup matchgroup=formatreBracketDelim start=/\\\@<!\[\^\?/ skip=/\\\]/ end=/\]/ contains=formatrePosixClass,formatreBadPosix,formatreCharRange,formatreEscape,keepend
syntax match formatreCharRange /[a-zA-Z0-9]-[a-zA-Z0-9]/ contained
syntax region formatreParenGroup matchgroup=formatreParentDelim start=/\\\@<!(/ skip=/\\)/ end=/)/ contains=formatreAnchor,formatreAlternation,formatreQuantifier,formatreEscape,formatreBackref,formatreBracketGroup,formatreParenGroup,formatreDot keepend
syntax match formatreDot /\\\@<!\./

highlight default link formatreShebang 		PreProc
highlight default link formatreComment 		Comment
highlight default link formatreAnchor		Statement
highlight default link formatreAlternation	Operator
highlight default link formatreParenGroup	Delimiter
highlight default link formatreBracketDelim	Type
highlight default link formatrePosixClass	Special
highlight default link formatreBadPosix		Error
highlight default link formatreCharRange	Constant
highlight default link formatreQuantifier	Number
highlight default link formatreEscape		SpecialChar
highlight default link formatreBackref		Identifier
highlight default link formatreDot		Special

let b:current_syntax = "formatre"
