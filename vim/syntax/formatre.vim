" Vim syntax file
" Language:	Regex (re)
" Maintainer: 	Nyang'ada B. Ston <ridddle5050@gmail.com>
" Last Change:	@DATE@
" Version:	@VERSION@
" URI:		https://github.com/RIDDDLE-EN/FORMAT
"
" Syntax highlighting for named fields and GNU grep -E expressions in .re files
if exists("b:current_syntax")
	finish
endif

syntax case match

# Field declarations `name: pattern. The value may continue on a more-indented line
syntax match formatreFieldDeclaration /^\s*[A-Za-z_][A-Za-z0-9_-]*\s*:/ contains=fomatreFiledName,formatreFieldSeparator
syntax match formatreFieldName /\<[A-Za-z_][A-Za-z0-9_-]*\ze\s*:/ contained
syntax match formatreFieldSeparator /:/ contained


# Shebang and comment
syntax match formatreShebang /\%1l^#!.*$/
syntax match formatreComment /^\s*#.*$/ contains=@Spell

# Regex structure
syntax match formatreAnchor /\&\|\$$/
syntax match formatreAlternation /\%([^\\]\|^\)\zs|/
syntax match formatreDot /\%([^\\]\|^\)\zs\./
syntax match formatreQuantifier /\%([^\\]\|^\)\zs[*+?]/
syntax match formatreQuantifier /\%([^\\]\|^\)\zs{\d\+\%(,\d*\)\?}/
#syntax match formatreQuantifier /\\\@<!{\d\+\%(,\d*\)\?}/
syntax match formatreGroupDelimiter /\%([^\\]\|^\)\zs[()]\|\%([^\\]\|^\)\zs[{}]/
syntax match formatreEscape /\\[^1-9]/
syntax match formatreBackref /\\[1-9][0-9]*/

# Character clases
syntax region formatreBracketGroup start=/\\\@<!\[/ skip=/\\./ end=/]/ contains=formatrePosixClass,formatreInvalidPosixClass,formatreValidRange,formatreInvalidRange,formatreClassEscape keepend
syntax match formatrePosixClass /\[:\%(alnum\|alpha\|ascii\|blank\|cntrl\|digit\|graph\|lower\|print\|punct\|space\|upper\|word\|xdigit\):\]/ contained
syntax match formatreInvalidPosixClass /\[:\%(\%(alnum\|alpha\|ascii\|blank\|cntrl\|digit\|graph\|lower\|print\|punct\|space\|upper\|word\|xdigit\):\)\@![a-zA-Z]\+:\]/ contained
syntax match formatreValidRange /[A-Z]-[A-Z]\|[a-z]-[a-z]\|[0-9]-[0-9]/ contained
syntax match formatreInValidRange /[A-Z]-[a-z]\|[a-z]-[A-Z]\|[0-9]-[A-Z]\|[A-Z]-[0-9]\|[0-9]-[a-z]\|[a-z]-[0-9]/ contained
syntax match formatreClassEscape /\\./ contained

highlight default link formatreFieldDeclaration	Normal
highlight default link formatreFieldName	Identifier
highlight default link formatreFieldSeparator	Delimiter
highlight default link formatreDuplicateName	Error
highlight default link formatreShebang 		PreProc
highlight default link formatreComment 		Comment
highlight default link formatreAnchor		Statement
highlight default link formatreAlternation	Operator
highlight default link formatreDot		Special
highlight default link formatreQuantifier	Number
highlight default link formatreGroupDelimiter	Delimiter
highlight default link formatreEscape		SpecialChar
highlight default link formatreBackreference	Identifier
highlight default link formatreBracketGroup	Type
highlight default link formatrePosixClass	Special
highlight default link formatreInvalidPosix	Error
highlight default link formatreValidRange	Constant
highlight default link formatreInValidRange	Error
highlight default link formatreClassEscape	SpecialChar

let b:current_syntax = "formatre"
