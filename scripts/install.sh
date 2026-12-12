#!/usr/bin/env bash
# Install format into PREFIX. DESTDIR supports package staging and local testing.

set -euo pipefail

ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
PREFIX=${PREFIX:-/usr/local}
DESTDIR=${DESTDIR:-}
VERSION=${VERSION:-0.1.1}

install -d \
    "$DESTDIR$PREFIX/bin" \
    "$DESTDIR$PREFIX/lib/format/bin" \
    "$DESTDIR$PREFIX/lib/format/lib/format" \
    "$DESTDIR$PREFIX/share/format/examples" \
    "$DESTDIR$PREFIX/share/bash-completion/completions" \
    "$DESTDIR$PREFIX/share/man/man1" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/ftdetect" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/ftplugin" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/syntax"

install -m 755 "$ROOT/bin/format" "$DESTDIR$PREFIX/lib/format/bin/format"
for helper in format-test-input format-test-input.mismatch format-test-regex; do
    install -m 755 "$ROOT/bin/$helper" "$DESTDIR$PREFIX/lib/format/bin/$helper"
    ln -sfn "../lib/format/bin/$helper" "$DESTDIR$PREFIX/bin/$helper"
done
install -m 644 "$ROOT"/lib/format/*.sh "$DESTDIR$PREFIX/lib/format/lib/format/"
install -m 644 "$ROOT"/share/examples/* "$DESTDIR$PREFIX/share/format/examples/"
printf '%s\n' "$VERSION" > "$DESTDIR$PREFIX/share/format/version"
chmod 644 "$DESTDIR$PREFIX/share/format/version"

ln -sfn ../lib/format/bin/format "$DESTDIR$PREFIX/bin/format"
install -m 644 "$ROOT/completions/format.bash" \
    "$DESTDIR$PREFIX/share/bash-completion/completions/format"
install -m 644 "$ROOT/vim/ftdetect/formatre.vim" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/ftdetect/formatre.vim"
install -m 644 "$ROOT/vim/ftplugin/formatre.vim" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/ftplugin/formatre.vim"
install -m 644 "$ROOT/vim/syntax/formatre.vim" \
    "$DESTDIR$PREFIX/share/vim/vimfiles/syntax/formatre.vim"

sed -e "s/@VERSION@/$VERSION/g" -e "s/@DATE@/$(date -u '+%B %Y')/g" \
    "$ROOT/man/format.1" | gzip -9n > "$DESTDIR$PREFIX/share/man/man1/format.1.gz"

printf 'Installed format %s under %s\n' "$VERSION" "$PREFIX"
if [[ -n $DESTDIR ]]; then
    printf 'Staged files under %s\n' "$DESTDIR"
fi
