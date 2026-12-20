" Syntax highlighting for named fields and GNU grep -E expressions in .re files.
if exists('b:current_syntax')
    finish
endif

syntax case match

" Field declarations use a YAML-like `name: pattern` form. The value may
" continue on a more-indented line; regex syntax below applies there too.
syntax match formatreFieldDeclaration /^\s*[A-Za-z_][A-Za-z0-9_-]*\s*:/ contains=formatreFieldName,formatreFieldSeparator
syntax match formatreFieldName /\<[A-Za-z_][A-Za-z0-9_-]*\ze\s*:/ contained
syntax match formatreFieldSeparator /:/ contained

" A shebang is also a comment, but gets its own highlight group.
syntax match formatreShebang /\%1l^#!.*$/
syntax match formatreComment /^\s*#.*$/ contains=formatreShebang,@Spell

" Regex structure.
syntax match formatreAnchor /\^\|\$$/
syntax match formatreAlternation /\%([^\\]\|^\)\zs|/
syntax match formatreDot /\%([^\\]\|^\)\zs\./
syntax match formatreQuantifier /\%([^\\]\|^\)\zs[*+?]/
syntax match formatreQuantifier /\%([^\\]\|^\)\zs{\d\+\%(,\d*\)\?}/
syntax match formatreGroupDelimiter /\%([^\\]\|^\)\zs[()]\|\%([^\\]\|^\)\zs[{}]/
syntax match formatreEscape /\\[^1-9]/
syntax match formatreBackreference /\\[1-9][0-9]*/

" Character classes. Valid POSIX names are intentionally enumerated so typos
" such as [:aplha:] are visible as errors rather than looking plausible.
syntax region formatreBracketGroup start=/\\\@<!\[/ skip=/\\./ end=/]/ contains=formatrePosixClass,formatreInvalidPosixClass,formatreValidRange,formatreInvalidRange,formatreClassEscape keepend
syntax match formatrePosixClass /\[:\%(alnum\|alpha\|ascii\|blank\|cntrl\|digit\|graph\|lower\|print\|punct\|space\|upper\|word\|xdigit\):\]/ contained
syntax match formatreInvalidPosixClass /\[:\%(\%(alnum\|alpha\|ascii\|blank\|cntrl\|digit\|graph\|lower\|print\|punct\|space\|upper\|word\|xdigit\):\)\@![a-zA-Z]\+:\]/ contained
syntax match formatreValidRange /[A-Z]-[A-Z]\|[a-z]-[a-z]\|[0-9]-[0-9]/ contained
syntax match formatreInvalidRange /[A-Z]-[a-z]\|[a-z]-[A-Z]\|[0-9]-[A-Z]\|[A-Z]-[0-9]\|[0-9]-[a-z]\|[a-z]-[0-9]/ contained
syntax match formatreClassEscape /\\./ contained

highlight default link formatreFieldDeclaration Normal
highlight default link formatreFieldName Identifier
highlight default link formatreFieldSeparator Delimiter
highlight default link formatreDuplicateName Error
highlight default link formatreShebang PreProc
highlight default link formatreComment Comment
highlight default link formatreAnchor Statement
highlight default link formatreAlternation Operator
highlight default link formatreDot Special
highlight default link formatreQuantifier Number
highlight default link formatreGroupDelimiter Delimiter
highlight default link formatreEscape SpecialChar
highlight default link formatreBackreference Identifier
highlight default link formatreBracketGroup Type
highlight default link formatrePosixClass Special
highlight default link formatreInvalidPosixClass Error
highlight default link formatreValidRange Constant
highlight default link formatreInvalidRange Error
highlight default link formatreClassEscape SpecialChar

let b:current_syntax = 'formatre'
