#!/usr/bin/env bash

set -uo pipefail

usage() {
    printf 'Usage: %s PATH-TO-FORMAT-BINARY\n' "$0" >&2
    exit 2
}

[[ $# -eq 1 ]] || usage
BIN=$(cd -P -- "$(dirname -- "$1")" && pwd)/$(basename -- "$1")
[[ -x $BIN ]] || { printf 'Not executable: %s\n' "$BIN" >&2; exit 2; }
ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
INPUT=$ROOT/share/examples/input-file
MISMATCH_INPUT=$ROOT/share/examples/input-file.mismatch
REGEX=$ROOT/share/examples/regex-file
TMP=$(mktemp -d "${TMPDIR:-/tmp}/format-tests.XXXXXXXX") || exit 2
trap 'rm -rf -- "$TMP"' EXIT

PASS=0
FAIL=0

pass() {
    PASS=$((PASS + 1))
    printf '[PASS] %s\n' "$1"
}

fail() {
    FAIL=$((FAIL + 1))
    printf '[FAIL] %s\n' "$1" >&2
}

assert_success() {
    local description=$1
    shift
    if "$@"; then pass "$description"; else fail "$description"; fi
}

assert_failure() {
    local description=$1
    shift
    if "$@" >/dev/null 2>&1; then fail "$description"; else pass "$description"; fi
}

assert_contains() {
    local description=$1 expected=$2 actual=$3
    if [[ $actual == *"$expected"* ]]; then pass "$description"; else fail "$description"; fi
}

assert_not_contains() {
    local description=$1 forbidden=$2 actual=$3
    if [[ $actual != *"$forbidden"* ]]; then pass "$description"; else fail "$description"; fi
}

assert_success 'help exits successfully' "$BIN" --help
assert_contains 'help documents --fields' '--fields' "$("$BIN" --help 2>&1)"
assert_success 'version exits successfully' "$BIN" --version
assert_failure 'no positional arguments are rejected' "$BIN"
assert_failure 'one positional argument is rejected' "$BIN" "$INPUT"
assert_failure 'extra positional arguments are rejected' "$BIN" "$INPUT" "$REGEX" extra
assert_failure 'unknown options are rejected' "$BIN" --unknown "$INPUT" "$REGEX"
assert_success 'short option bundles are accepted' "$BIN" -CS --output="$TMP/bundle.tsv" "$INPUT" "$REGEX"

EMPTY_RE=$TMP/empty.re
: > "$EMPTY_RE"
assert_failure 'empty regex files are rejected' "$BIN" "$INPUT" "$EMPTY_RE"

LEGACY_INPUT=$ROOT/tests/distros/distros.txt
LEGACY_MISMATCH=$ROOT/tests/distros/distros.mismatch
LEGACY_REGEX=$ROOT/tests/distros/regex-file.re
assert_success 'original distro fixture remains compatible' \
    "$BIN" --nocolor --output "$TMP/legacy.tsv" "$LEGACY_INPUT" "$LEGACY_REGEX"
assert_failure 'original distro mismatch fixture is correctly rejected' \
    "$BIN" --nocolor --output "$TMP/legacy-mismatch.tsv" "$LEGACY_MISMATCH" "$LEGACY_REGEX"

TABLE=$TMP/table.tsv
assert_success 'named fields can be written to an output file' \
    "$BIN" --show-fields --nocolor --output "$TABLE" "$INPUT" "$REGEX"
assert_success 'output file is created' test -s "$TABLE"
assert_contains 'header contains named fields' 'distro  version  date' "$(head -n 1 "$TABLE")"
assert_contains 'first row has the expected match' 'Fedora' "$(sed -n '2p' "$TABLE")"
assert_contains 'last row has the expected match' 'Ubuntu' "$(sed -n '4p' "$TABLE")"

STDOUT=$($BIN --output=1 --show-fields --nocolor "$INPUT" "$REGEX" 2>&1)
assert_contains 'stdout mode numbers the first data row from one' '     1  Fedora' "$STDOUT"
assert_contains 'stdout mode displays the header' 'distro' "$STDOUT"
assert_not_contains 'nocolor suppresses ANSI escapes' $'\033[' "$STDOUT"
COLOR_STDOUT=$($BIN --output=1 "$INPUT" "$REGEX" 2>&1)
assert_contains 'default stdout mode applies ANSI colors' $'\033[' "$COLOR_STDOUT"

DEFAULT_DIR=$TMP/default-output
mkdir -p "$DEFAULT_DIR"
( cd "$DEFAULT_DIR" && "$BIN" --nocolor "$INPUT" "$REGEX" ) &&
    [[ -s $DEFAULT_DIR/output.tsv ]] && pass 'default output.tsv is created in the current directory' ||
    fail 'default output.tsv is created in the current directory'

SERIAL=$($BIN --output=1 --serial --show-fields --nocolor "$INPUT" "$REGEX" 2>&1)
assert_contains 'serial mode outputs distro values on one line' 'Fedora      Debian      Ubuntu' "$SERIAL"
assert_contains 'serial mode outputs version values on one line' '40          24.04       12' "$SERIAL"
assert_contains 'serial mode outputs field names as labels' 'version' "$SERIAL"

APPEND=$TMP/append.tsv
assert_success 'default output can be created' "$BIN" --nocolor --output "$APPEND" "$INPUT" "$REGEX"
assert_success 'append option appends a second table' "$BIN" --append --nocolor --output "$APPEND" "$INPUT" "$REGEX"
[[ $(wc -l < "$APPEND") -eq 6 ]] && pass 'append doubles the output row count' || fail 'append doubles the output row count'

assert_failure 'uneven field counts are detected' "$BIN" --nocolor --output "$TMP/mismatch.tsv" "$MISMATCH_INPUT" "$REGEX"
MISMATCH_ERR=$TMP/mismatch.err
if ! "$BIN" --nocolor --output "$TMP/ignored.tsv" --ignore "$MISMATCH_INPUT" "$REGEX" 2>"$MISMATCH_ERR"; then
    fail '--ignore permits uneven field counts'
else
    pass '--ignore permits uneven field counts'
fi

NO_MATCH_RE=$TMP/no-match.re
cat > "$NO_MATCH_RE" <<'REGEX'
name: ^not-present-anywhere$
distro: ^(Debian|Fedora|Ubuntu)$
REGEX
if "$BIN" --nocolor --output "$TMP/no-match.tsv" "$INPUT" "$NO_MATCH_RE" >"$TMP/no-match.out" 2>"$TMP/no-match.err"; then
    fail 'a field with no matches fails by default'
else
    grep -q 'matched no input lines' "$TMP/no-match.err" && pass 'no-match fields produce an actionable error' || fail 'no-match fields produce an actionable error'
fi
if "$BIN" --ignore --nocolor --output "$TMP/no-match-ignored.tsv" "$INPUT" "$NO_MATCH_RE" >"$TMP/no-match-ignored.out" 2>"$TMP/no-match-ignored.err"; then
    grep -q 'warning: field name matched no input lines' "$TMP/no-match-ignored.err" && pass '--ignore permits and warns about empty fields' || fail '--ignore permits and warns about empty fields'
else
    fail '--ignore permits an empty field'
fi

BAD_RE=$TMP/bad.re
printf '[\n' > "$BAD_RE"
assert_failure 'invalid regular expressions are rejected' "$BIN" --ignore "$INPUT" "$BAD_RE"

FIELD_DIR=$TMP/field-output
mkdir -p "$FIELD_DIR"
assert_success 'formatted numbered field filenames are supported' \
    "$BIN" --nocolor --output "$TMP/with-fields.tsv" --fields="$FIELD_DIR/field_%04d.txt" "$INPUT" "$REGEX"
assert_success 'first numbered field file exists' test -s "$FIELD_DIR/field_0001.txt"
assert_success 'second numbered field file exists' test -s "$FIELD_DIR/field_0002.txt"
assert_contains 'field file contains only its extracted values' 'Fedora' "$(cat "$FIELD_DIR/field_0001.txt")"

DEFAULT_FIELDS=$TMP/default-fields
mkdir -p "$DEFAULT_FIELDS"
(
    cd "$DEFAULT_FIELDS" || exit 1
    "$BIN" --fields --nocolor --output "$TMP/default-fields-table.tsv" "$INPUT" "$REGEX"
) && [[ -s $DEFAULT_FIELDS/distro && -s $DEFAULT_FIELDS/version && -s $DEFAULT_FIELDS/date ]] &&
    pass '--fields without a pattern uses declared field names as filenames' ||
    fail '--fields without a pattern uses declared field names as filenames'
assert_contains 'named distro field file contains extracted distro values' 'Fedora' "$(cat "$DEFAULT_FIELDS/distro")"

YAML_REGEX=$TMP/yaml-style.re
cat > "$YAML_REGEX" <<'REGEX'
#!/usr/bin/env format
# Inline, multiline, and tab-separated declarations are accepted.
distro:
    ^(Debian|Fedora|Ubuntu)$
version:	^[0-9]+(\.[0-9]+)?$
date:
	^[0-9]{4}-[0-9]{2}-[0-9]{2}$
REGEX
YAML_FIELDS=$TMP/yaml-fields
mkdir -p "$YAML_FIELDS"
(
    cd "$YAML_FIELDS" || exit 1
    "$BIN" --fields --show-fields --nocolor --output "$TMP/yaml-fields-table.tsv" "$INPUT" "$YAML_REGEX"
) && [[ -s $YAML_FIELDS/distro && -s $YAML_FIELDS/version && -s $YAML_FIELDS/date ]] &&
    pass 'YAML-style multiline and tab-separated named fields are parsed and written' ||
    fail 'YAML-style multiline and tab-separated named fields are parsed and written'
assert_contains 'multiline named field is represented in table headers' 'distro  version  date' "$(head -n 1 "$TMP/yaml-fields-table.tsv")"

MIXED_REGEX=$TMP/mixed.re
cat > "$MIXED_REGEX" <<'REGEX'
distro: ^(Debian|Fedora|Ubuntu)$
^[0-9]+(\.[0-9]+)?$
date: ^[0-9]{4}-[0-9]{2}-[0-9]{2}$
REGEX
MIXED_FIELDS=$TMP/mixed-fields
mkdir -p "$MIXED_FIELDS"
(
    cd "$MIXED_FIELDS" || exit 1
    "$BIN" --fields --nocolor --output "$TMP/mixed-fields-table.tsv" "$INPUT" "$MIXED_REGEX"
) && [[ -s $MIXED_FIELDS/distro && -s $MIXED_FIELDS/field_2 && -s $MIXED_FIELDS/date ]] &&
    pass 'unnamed fields in a mixed regex file receive their positional field_N name' ||
    fail 'unnamed fields in a mixed regex file receive their positional field_N name'

UNNAMED_REGEX=$TMP/unnamed.re
cat > "$UNNAMED_REGEX" <<'REGEX'
^(Debian|Fedora|Ubuntu)$
^[0-9]+(\.[0-9]+)?$
^[0-9]{4}-[0-9]{2}-[0-9]{2}$
REGEX
UNNAMED_FIELDS=$TMP/unnamed-fields
mkdir -p "$UNNAMED_FIELDS"
(
    cd "$UNNAMED_FIELDS" || exit 1
    "$BIN" --fields --nocolor --output "$TMP/unnamed-fields-table.tsv" "$INPUT" "$UNNAMED_REGEX"
) && [[ -s $UNNAMED_FIELDS/field_1 && -s $UNNAMED_FIELDS/field_2 && -s $UNNAMED_FIELDS/field_3 ]] &&
    pass 'fully unnamed regex files retain field_1, field_2, and field_3 filenames' ||
    fail 'fully unnamed regex files retain field_1, field_2, and field_3 filenames'

DUPLICATE_REGEX=$TMP/duplicate.re
cat > "$DUPLICATE_REGEX" <<'REGEX'
name: ^(Debian|Fedora|Ubuntu)$
name:
    ^[0-9]+(\.[0-9]+)?$
REGEX
if "$BIN" --fields --nocolor --output "$TMP/duplicate.tsv" "$INPUT" "$DUPLICATE_REGEX" >"$TMP/duplicate.out" 2>"$TMP/duplicate.err"; then
    fail 'duplicate field names are rejected'
else
    grep -q "duplicate field name 'name'" "$TMP/duplicate.err" && pass 'duplicate field names are rejected with a useful error' || fail 'duplicate field names are rejected with a useful error'
fi
assert_failure 'duplicate field names are rejected even when --fields is not requested' \
    "$BIN" --nocolor --output "$TMP/duplicate-without-fields.tsv" "$INPUT" "$DUPLICATE_REGEX"

GENERATED_COLLISION_REGEX=$TMP/generated-collision.re
cat > "$GENERATED_COLLISION_REGEX" <<'REGEX'
field_2: ^(Debian|Fedora|Ubuntu)$
^[0-9]+(\.[0-9]+)?$
REGEX
assert_failure 'explicit names cannot collide with generated field_N names' \
    "$BIN" --fields --nocolor --output "$TMP/generated-collision.tsv" "$INPUT" "$GENERATED_COLLISION_REGEX"

MISSING_CONTINUATION_REGEX=$TMP/missing-continuation.re
printf 'date:\n^[0-9]{4}-[0-9]{2}-[0-9]{2}$\n' > "$MISSING_CONTINUATION_REGEX"
assert_failure 'a multiline named expression must be indented below its name' \
    "$BIN" --nocolor --output "$TMP/missing-continuation.tsv" "$INPUT" "$MISSING_CONTINUATION_REGEX"

assert_failure 'unsafe printf conversions in field patterns are rejected' \
    "$BIN" --fields='field_%s' --nocolor --output "$TMP/invalid-pattern.tsv" "$INPUT" "$REGEX"
assert_failure 'output cannot overwrite an input file' \
    "$BIN" --nocolor --output "$INPUT" "$INPUT" "$REGEX"

SPACE_INPUT="$TMP/input with spaces.txt"
cp -- "$INPUT" "$SPACE_INPUT"
assert_success 'paths containing spaces are handled safely' \
    "$BIN" --nocolor --output "$TMP/space output.tsv" "$SPACE_INPUT" "$REGEX"

HELPER_INPUT=$("$ROOT/bin/format-test-input")
HELPER_REGEX=$("$ROOT/bin/format-test-regex")
[[ -r $HELPER_INPUT && -r $HELPER_REGEX ]] && pass 'example helper commands print readable fixture paths' || fail 'example helper commands print readable fixture paths'

printf '\nTest summary: %d passed, %d failed\n' "$PASS" "$FAIL"
((FAIL == 0))
