#!/usr/bin/env bash
set -u

usage() {
	cat >&2 <<'EOF'
USAGE: ./tests/test_format.sh <path-to-binary>
Example:
	shc -r -f src/format -o /tmp/format_test
	./tests/test_format.sh /tmp/format_test
EOF
	exit 1
}

BIN_PATH="${1:-}"

[[ -z "$BIN_PATH" ]] && usage

if [[ ! -x "$BIN_PATH" ]]; then
	printf "Error: '%s' does not exist or not executable.\n" "$BIN_PATH" >&2
	exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

PASS=0
FAIL=0

pass() {
	printf "[PASS] %s\n" "$1"
	(( PASS++ ))
}

fail() {
	printf "[FAIL] %s\n" "$1" >&2
	(( FAIL++ ))
}


REGEX_10="$tmp/ten_fields.re"
cat > "$REGEX_10" <<'EOF'
#!/usr/bin/format
# comment and shebangs should be skipped
^TAG_[A-Z]{3}_[0-9]{2}$
^IP:[0-9]{1,3}(\.[0-9]{1,3}){3}$
^HEX:[0-9A-F]{6}$
^UID:sr[0-9]{2}-[0-9]{4}$
^DT:2026-[0-9]{2}-[0-9]{2}$
^TM:[0-9]{2}:[0-9]{2}:[0-9]{2}$
^VAL:[0-9]{2}\.[0-9]{2}$
^PRT:[1-9][0-9]{3,4}$
^STS:(OK|WARN|ERR|IDLE)$
^ZN:Z[0-9]{2}$
EOF


ROWS=12
GOOD_10="$tmp/good_10.txt"
: > "$GOOD_10"

for (( r = 1; r <= ROWS; r++ )); do
	printf "TAG_ABC_%02d\n" "$(( (r * 7) % 99 + 1 ))" >> "$GOOD_10"
	printf "IP:192.168.1.%d\n" "$(( (r * 11) % 240 + 10 ))" >> "$GOOD_10"
	printf "HEX:%06X\n" "$(( r * 105432 + 1671680 ))" >> "$GOOD_10"
	printf "UID:sr%02d-%04d\n" "$(( (97 + (r % 26)) % 100 ))" "$(( r * 317 % 9000 + 1000 ))" >> "$GOOD_10"
	printf "DT:2026-%02d-%02d\n" "$(( (r % 12) + 1 ))" "$(( (r % 28) + 1 ))">> "$GOOD_10"
	printf "TM:%02d:%02d:%02d\n" "$(( (r * 3) % 24 ))" "$(( (r * 5) % 60 ))" "$(( (r * 9) % 60 ))" >> "$GOOD_10"
	printf "VAL:%02d.%02d\n" "$(( (r * 13) % 90 + 10 ))" "$(( (r * 44) % 67 ))" >> "$GOOD_10"
	printf "PRT:%d\n" "$(( 1024 + r * 250 ))" >> "$GOOD_10"

	case $(( r % 4 )) in
		0) printf "STS:OK\n" >> "$GOOD_10" ;;
		1) printf "STS:WARN\n" >> "$GOOD_10" ;;
		2) printf "STS:ERR\n" >> "$GOOD_10" ;;
		3) printf "STS:IDLE\n" >> "$GOOD_10" ;;
	esac
	printf "ZN:Z%02d\n" "$(( (r % 9) + 1 ))" >> "$GOOD_10"
done

while IFS= read -r re; do
	[[ -z "${re//[[:space:]]/}" || "$re" =~ ^[[:space:]]*# ]] && continue
	cnt=$(grep -Ec "$re" "$GOOD_10")
	if [[ "$cnt" -ne "$ROWS" ]]; then
		fail "Generator mismatch for '$re': expected $ROWS, got $cnt"
	fi
done < "$REGEX_10"

SHUF_10="$tmp/shuffled_10.txt"
shuf "$GOOD_10" > "$SHUF_10"

make_mismatch_file() {
	local out_file="$1"
	shift
	cp "$SHUF_10" "$out_file"
	
	for field_idx in "$@"; do
		case "$field_idx" in
			1) printf "TAG_ZZZ_99\n" >> "$out_file" ;;
			2) printf "IP:10.10.10.99\n" >> "$out_file" ;;
			3) printf "HEX:FFFFFF\n" >> "$out_file" ;;
			4) printf "UID:zz55-9999\n" >> "$out_file" ;;
			5) printf "DT:2026-12-31\n" >> "$out_file" ;;
			6) printf "TM:23:59:59\n" >> "$out_file" ;;
			7) printf "VAL:99.99\n" >> "$out_file" ;;
			8) printf "PRT:65535\n" >> "$out_file" ;;
			9) printf "STS:OK\n" >> "$out_file" ;;
			10) printf "ZN:Z99\n" >> "$out_file" ;;
		esac
	done
}

if "$BIN_PATH" --help 2>&1 | grep -q "USAGE:" && "$BIN_PATH" -h 2>&1 | grep -q "USAGE:"; then
	pass "Help flags (-h and --help)"
else
	fail "Help flags (-h and --help)"
fi

if ! "$BIN_PATH" >/dev/null 2>&1; then
	pass "Exits non-zero when no arguments are supplied"
else
	fail "Should exit non-zero when no arguments are supplied"
fi

if ! "$BIN_PATH" "$SHUF_10" >/dev/null 2>&1; then
	pass "Exits non-zero when only 1 positional argumet is supplied"
else
	fail "Should exit non-zero when only 1 positional argumet is supplied"
fi

if ! "$BIN_PATH" "$SHUF_10" "$REGEX_10" "$tmp/extra_arg" >/dev/null 2>&1; then
	pass "Exits non-zero when too many positional arguments are supplied"
else
	fail "Should exit non-zero when too many positional arguments are supplied"
fi

if ! "$BIN_PATH" "$SHUF_10" "$tmp/missing_regex.re" >/dev/null 2>&1; then
	pass "Exits non-zero when regex file does not exist"
else
	fail "Should exit non-zero when regex file does not exist"
fi

if ! "$BIN_PATH" --unknown-opt "$SHUF_10" "$REGEX_10" >/dev/null 2>&1; then
	pass "Rejects unknown long option"
else
	fail "Should reject unkown long option"
fi

if ! "$BIN_PATH" "$tmp/missing_file.txt" "$REGEX_10" >/dev/null 2>&1; then
	pass "Exits non-zero when input file does not exist"
else
	fail "Should exit non-zero when input file does not exist"
fi


MM_SINGLE="$tmp/mm_single.txt"
make_mismatch_file "$MM_SINGLE" 3
if ! "$BIN_PATH" --nocolor "$MM_SINGLE" "$REGEX_10" >"$tmp/mm_s_out" 2>"$tmp/mm_s_err" &&
	grep -q "FIELD MISMATCH" "$tmp/mm_s_err" &&
	grep -q "Field 3: 13" "$tmp/mm_s_err"; then
	pass "Single-field mismatch (Field 3: 12 vs 12) detected and highlighted"
else
	fail "Single-field mismatch detection/highlighting"
fi

MM_SPLIT="$tmp/mm_50_50.txt"
make_mismatch_file "$MM_SPLIT" 1 2 3 4 5
if ! "$BIN_PATH" "$MM_SPLIT" "$REGEX_10" >"$tmp/mm_50_out" 2>"$tmp/mm_50_err" &&
	grep -q "FIELD MISMATCH" "$tmp/mm_50_err" &&
	grep -q "Field 9: 12" "$tmp/mm_50_err"; then
	pass "50/50 split mismatch (5 vs 5 of 10 fields) detected with 2nd-half emphasis"
else
	fail "50/50 split mismatch detection/highlighting"
fi

IGN_OUT="$tmp/ignored_10.tsv"
if "$BIN_PATH" --ignore --nocolor --output "$IGN_OUT" "$MM_SINGLE" "$REGEX_10" >/dev/null 2>&1 &&
	[[ -s "$IGN_OUT" ]] &&
	! grep -qF $'\033[' "$IGN_OUT"; then
	pass "--ignore with --nocolor writes uncolored despite mismatch"
else
	fail "--ignore with --nocolor"
fi



WORK_DIR="$tmp/work"
WORK_BIN_PATH="$WORK_DIR/src/format"
mkdir -p "$WORK_DIR/src"

WORK_FILES=("BIN" "SHUF" "REGEX")
i=0
for file in "$BIN_PATH" "$SHUF_10" "$REGEX_10"; do
	cat "$file" > "$WORK_DIR/${WORK_FILES[i]}"
	(( i++ ))
done

if (
	cd "$WORK_DIR" || exit 1
	chmod 755 $WORK_DIR/BIN
	$WORK_DIR/BIN $WORK_DIR/SHUF $WORK_DIR/REGEX >/dev/null 2>&1 || exit 1
	[[ -f output.tsv ]] || exit 1

	tokens_first_row=$(head -n 1 output.tsv | awk '{print NF}')
	last_col=$(head -n 1 output.tsv | awk '{print $NF}')
	rows=$(wc -l < output.tsv)
	[[ "$tokens_first_row" -eq 10 && "$rows" -eq "$ROWS" ]] || exit 1
	[[ "$last_col" =~ ^ZN:Z[0-9]{2}$ ]] || exit 1

	$WORK_DIR/BIN $WORK_DIR/SHUF $WORK_DIR/REGEX >/dev/null 2>&1 || exit 1
	rows_after_overwrite=$(wc -l < output.tsv)
	[[ "$rows_after_overwrite" -eq "$ROWS" ]] || exit 1

	$WORK_DIR/BIN --append $WORK_DIR/SHUF $WORK_DIR/REGEX >/dev/null 2>&1 || exit 1
	rows_after_append=$(wc -l < output.tsv)
	[[ "$rows_after_append" -eq $(( ROWS * 2 )) ]] || exit 1
); then
	pass "10-field output (ignoring comments/shebang), overwrite, and --append"
else
	fail "10-field output, overwrite, or --append"
fi

CUSTOM_OUT="$tmp/custom_10.tsv"
STDOUT_COL=$("$BIN_PATH" --output=1 "$SHUF_10" "$REGEX_10" 2>/dev/null)
STDOUT_NO_COL=$("$BIN_PATH" -o 1 -C "$SHUF_10" "$REGEX_10" 2>/dev/null)

if "$BIN_PATH" --output "$CUSTOM_OUT" "$SHUF_10" "$REGEX_10" >/dev/null 2>&1 &&
	[[ -s "$CUSTOM_OUT" ]] &&
	printf "%s" "$STDOUT_COL" | grep -q $'\033\[' &&
	! printf "%s" "$STDOUT_NO_COL" | grep -q $'\033\['; then
	pass "Custom --output file, colored stdout (--output=1), and -C suppression"
else
	fail "Custom --output file or stdout color toggling"
fi

printf "\nTest Summary: %d passed, %d failed\n" "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
