#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-/usr/local}
DESTDIR=${DESTDIR:-}

for command_name in format format-test-input format-test-input.mismatch format-test-regex; do
    rm -f -- "$DESTDIR$PREFIX/bin/$command_name"
done
rm -rf -- "$DESTDIR$PREFIX/lib/format" "$DESTDIR$PREFIX/share/format"
rm -f -- \
    "$DESTDIR$PREFIX/share/bash-completion/completions/format" \
    "$DESTDIR$PREFIX/share/man/man1/format.1.gz" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/ftdetect/formatre.vim" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/ftplugin/formatre.vim" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/syntax/formatre.vim"
printf 'Removed format from %s\n' "$PREFIX"
