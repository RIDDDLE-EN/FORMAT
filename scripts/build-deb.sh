#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${1:-}
OUTPUT_DIR=${2:-$ROOT/dist}

[[ -n $VERSION ]] || { printf 'Usage: %s VERSION [OUTPUT-DIR]\n' "$0" >&2; exit 2; }
[[ $VERSION =~ ^[0-9][0-9A-Za-z.+:~_-]*$ ]] || {
    printf 'Invalid Debian package version: %s\n' "$VERSION" >&2
    exit 2
}

mkdir -p -- "$OUTPUT_DIR"
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/format-deb.XXXXXXXX")
trap 'rm -rf -- "$STAGE"' EXIT

VERSION=$VERSION PREFIX=/usr DESTDIR="$STAGE/root" "$ROOT/scripts/install.sh"
PACKAGE="$STAGE/root/DEBIAN"
mkdir -p -- "$PACKAGE"
cat > "$PACKAGE/control" <<CONTROL
Package: format
Version: $VERSION
Section: utils
Priority: optional
Architecture: all
Maintainer: Nyang'ada Stone Bradley <ridddle5050@gmail.com>
Depends: bash (>= 4.3), grep, coreutils, gawk
Description: Arrange mixed text files into regex-defined fields
 format extracts lines from an input file using one extended regular
 expression per field, then displays the fields as aligned columns or
 serial rows. It includes Bash completion, Vim syntax support, examples,
 and documentation for learning Bash and maintaining shell projects.
CONTROL

chmod 755 "$STAGE/root" "$PACKAGE"
OUTPUT="$OUTPUT_DIR/format_${VERSION}_all.deb"
dpkg-deb --root-owner-group --build "$STAGE/root" "$OUTPUT" >/dev/null
printf 'Built %s\n' "$OUTPUT"
