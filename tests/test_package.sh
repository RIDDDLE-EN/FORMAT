#!/usr/bin/env bash
# Staged package and signed-APT repository integration tests.

set -euo pipefail

[[ $# -eq 1 ]] || { printf 'Usage: %s PATH-TO-DEB\n' "$0" >&2; exit 2; }
PACKAGE=$(cd -P -- "$(dirname -- "$1")" && pwd)/$(basename -- "$1")
[[ -s $PACKAGE ]] || { printf 'Missing package: %s\n' "$PACKAGE" >&2; exit 2; }
ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=$(dpkg-deb -f "$PACKAGE" Version)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/format-package-tests.XXXXXXXX")
trap 'rm -rf -- "$TMP"' EXIT

mkdir -p "$TMP/root"
dpkg-deb -x "$PACKAGE" "$TMP/root"
[[ -L $TMP/root/usr/bin/format ]]
[[ -x $TMP/root/usr/lib/format/bin/format ]]
[[ -s $TMP/root/usr/share/format/version ]]
[[ $(cat "$TMP/root/usr/share/format/version") == "$VERSION" ]]

"$TMP/root/usr/bin/format" --version | grep -Fxq "$VERSION"
"$TMP/root/usr/lib/format/bin/format" --show-fields --nocolor --output=1 \
    "$TMP/root/usr/share/format/examples/input-file" \
    "$TMP/root/usr/share/format/examples/regex-file" | grep -q 'Fedora'
"$TMP/root/usr/bin/format-test-input" | grep -q 'share/format/examples/input-file'

mkdir -p "$TMP/named-fields"
(
    cd "$TMP/named-fields"
    "$TMP/root/usr/bin/format" --fields --nocolor --output "$TMP/named-fields.tsv" \
        "$TMP/root/usr/share/format/examples/input-file" \
        "$TMP/root/usr/share/format/examples/regex-file"
)
[[ -s $TMP/named-fields/distro && -s $TMP/named-fields/version && -s $TMP/named-fields/date ]]
[[ -s $TMP/root/usr/share/vim/vimfiles/syntax/formatre.vim ]]
grep -q 'formatreDuplicateName' "$TMP/root/usr/share/vim/vimfiles/ftplugin/formatre.vim"

printf '[PASS] Debian package extracts, executes named-field output, and installs Vim support\n'

# Generate a disposable signing key so this test validates the real repository
# metadata workflow without putting any key material in the project directory.
mkdir -m 700 "$TMP/gnupg"
cat > "$TMP/keygen.conf" <<'KEY'
Key-Type: RSA
Key-Length: 2048
Name-Real: FORMAT Test Archive Key
Name-Email: format-test@example.invalid
Expire-Date: 1d
%no-protection
%commit
KEY
GNUPGHOME="$TMP/gnupg" gpg --batch --generate-key "$TMP/keygen.conf" >/dev/null 2>&1
FINGERPRINT=$(GNUPGHOME="$TMP/gnupg" gpg --batch --with-colons --list-secret-keys |
    awk -F: '$1 == "fpr" { print $10; exit }')
GNUPGHOME="$TMP/gnupg" gpg --armor --export "$FINGERPRINT" > "$TMP/archive-key.asc"

APT_PUBLIC_KEY_FILE="$TMP/archive-key.asc" \
APT_SIGNING_KEY_ID="$FINGERPRINT" \
GNUPGHOME="$TMP/gnupg" \
    "$ROOT/apt/publish-repo.sh" "$VERSION" "$(dirname -- "$PACKAGE")" "$TMP/site" >/dev/null

GNUPGHOME="$TMP/gnupg" gpg --verify \
    "$TMP/site/dists/stable/Release.gpg" "$TMP/site/dists/stable/Release" >/dev/null 2>&1
GNUPGHOME="$TMP/gnupg" gpg --verify "$TMP/site/dists/stable/InRelease" >/dev/null 2>&1
grep -q "^Version: $VERSION$" "$TMP/site/dists/stable/main/binary-amd64/Packages"
grep -q 'format-archive-key.asc' "$TMP/site/index.html"

printf '[PASS] APT package indexes and Release/InRelease signatures verify with the generated test key\n'
