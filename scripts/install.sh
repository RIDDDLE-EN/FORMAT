#!/usr/bin/env bash

print_usage() {
	printf "USAGE: ./install.sh <version> (e.g ./install.sh v1.2.3)\n" >&2
	exit 1
}

die() {
	printf "%s" "$1" >&2
	exit 1
}

parse() {
	local VERSION_RE='[0-9]+\.[0-9]+\.[0-9]+([.+~-][0-9A-Za-z.]+)?$'
	ROOT=$(find_project_root)
	if [[ "$#" -ne 1 ]]; then
		print_usage
	fi

	VERSION=${1#v}
	[[ $VERSION =~ ^$VERSION_RE ]] || die "Bad version '$VERSION'"

	EPOCH=${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct 2>/dev/null | date +%s)}
	export SOURCE_DATE_EPOCH=$EPOCH
	DATE=$(date -u -d "@$EPOCH" '+%B %Y')
}

find_project_root() {
	local dir
	dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

	while [[ "$dir" != "/" ]]; do
		if [[ -d "$dir/src" ]] && [[ -d "$dir/tests" ]]; then
			printf "%s\n" "$dir"
			return 0
		fi
		dir=$(dirname -- "$dir")
	done
	
	return 1
}

find_files() {
	SRC_PATH=$ROOT/src/format
	SRC_NAME=$(basename "$SRC_PATH")
	VIM_PATH=$ROOT/vim
	VIM_FILES=()

	while IFS= read -r -d '' vim_file; do
		VIM_FILES+=("$vim_file")
	done < <(find "$VIM_PATH" -type f -print0)

	MAN_PATH=$ROOT/man/format.1
	TESTS_PATH=$ROOT/tests/test_format.sh
	COMPLETION_PATH=$ROOT/completions/format.bash
}

exec_and_not_empty() {
	for file in "$@"; do
		if [[ -a "$file" ]] && file -b "$file" | grep "empty" >/dev/null 2>&1; then
			die "This file($file) is either (doesn't exist, is not an executable or is empty)"
		fi
	done
}

check_path() {
	for d in "$@"; do
		[[ -d "$d" ]] || mkdir -p "$d"
	done
}

shell_check() {
	if ! command -v shc >/dev/null; then
		printf "shc is needed but is not installed on this system\n"
		read -r -p "Do you want to install shc? (yes/no) > "

		if [[ "${REPLY^^}" =~ ^(Y|YES)$ ]]; then
			command -v apt-get >/dev/null || die "This installer needs apt (Debian , Ubuntu, Raspberry Pi OS, Kali, ...).\n" >&2

			if $SUDO apt-get update -qq &>/dev/null && 
				$SUDO apt-get install -y -qq shc &>/dev/null; then
				die "Error during installation. EXITING...\n" >&2
			fi
		else
			printf "Not installing shc\nNot installing %s.\n" "$SRC_NAME"
			exit 0
		fi
	fi
}

test_binary() {
	printf "Testing %s Binary\n" "$SRC_NAME"

	if "$WI_TEST" "$WI_SRC" >/dev/null; then
		printf "PASSED ALL THE TESTS\n"
	else
		die "FIX THIS FIRST\n"
	fi
}

install_m() {
	from=$1
	to=$2
	perm=${3:-644}
	
	$SUDO install -m "$perm" "$from" "$to" || die "Could not install $from to $to"
}

install_bin() {
	BIN=/usr/bin
	VERSION_DIR=/usr/lib/format
	check_path "$VERSION_DIR"
	WORK_INSTALL_BIN="$tmp/install_bin"
	mkdir -p "$WORK_INSTALL_BIN"

	for file in "$BIN/${SRC_NAME}"*; do
		filename=$(basename "$file")
		if [[ -h $file ]]; then
			echo "Removing $file"
			$SUDO rm -rf "$file"
		elif [[ "$file" =~ format_$VERSION_RE ]]; then
			$SUDO mv "$file" "$VERSION_DIR/$filename"
		fi
	done

	exec_and_not_empty "$SRC_PATH" "$TESTS_PATH"

	files=("SRC" "TEST")
	i=0
	for file in "$SRC_PATH" "$TESTS_PATH"; do
		work_file="$WORK_INSTALL_BIN"/"${files[i]}"
		install_m "$file" "$work_file" "755"
		exec_and_not_empty "$work_file"
		(( i++ ))
	done
	WI_SRC="$WORK_INSTALL_BIN"/SRC
	sed -e "s/@VERSION@/$VERSION/g" "$WI_SRC" > "$tmp/WI_SRC.tmp"
	install_m "$tmp/WI_SRC.tmp" "$WI_SRC" "755"
	WI_TEST="$WORK_INSTALL_BIN"/TEST
	WI_BIN="$WORK_INSTALL_BIN"/"${SRC_NAME}_$VERSION"

	exec_and_not_empty "$WI_SRC" "$WI_TEST"

	cd "$WORK_INSTALL_BIN" || die "cannot enter the working dir" 

	shell_check

	cat "$WI_SRC" > /home/ston/"WI_SRC"

	$SUDO shc -rf "$WI_SRC" -o "$WI_BIN" || die "Error when generating the binary"
	test_binary

	install_m "$WI_BIN" "$VERSION_DIR/${SRC_NAME}_$VERSION" "555"
	$SUDO ln -sf "$VERSION_DIR/${SRC_NAME}_$VERSION" "$BIN/${SRC_NAME}" || die "Could not create a symlink"
	echo "DONE INSTALLING THE %s BINARY" "$SRC_NAME"
	"$SRC_NAME" --help || die "Final command is not working"
}

install_completions() {
	COMPLETION_SITE=/usr/share/bash-completion/completions
	check_path "$COMPLETION_SITE"
	COMPLETION="$COMPLETION_SITE/$SRC_NAME"
	exec_and_not_empty "$COMPLETION_PATH"
	install_m "$COMPLETION_PATH" "$COMPLETION"
	. "$COMPLETION"
	printf "DONE INSTALLING COMPLETIONS FOR %s\n" "$SRC_NAME"
}

install_vim() {
	local VIM_SITE=/usr/share/vim/vimfiles
	check_path "$VIM_PATH" "$VIM_SITE"
	for file in $(locate "$VIM_SITE" --regex '\/(format)?re\.vim$' 2>/dev/null); do
		echo "Removing: $file"
		$SUDO rm -rf "$file"
	done
	VIM_SITE_D=("$VIM_SITE/ftdetect" "$VIM_SITE/syntax" "$VIM_SITE/ftplugin")
	site_idx=0
	for vim_file in "${VIM_FILES[@]}"; do
		site="${VIM_SITE_D[$site_idx]}"
		$SUDO mkdir -p "$site"
		install_m "$vim_file" "$site"
		(( site_idx++ ))
	done
	printf "DONE INSTALLING VIM PLUGIN FOR .re or env format files\n"
}

install_man() {
	local MAN_SITE=/usr/share/man/man1
	check_path "$MAN_SITE"
	sed -e "s/@VERSION@/$VERSION/g" -e "s/@DATE@/$DATE/g" "$MAN_PATH" | $SUDO gzip -9n >"$MAN_SITE/format.1.gz" || die "Failed to install man_page"

	printf "DONE INSTALLING MANPAGE FOR %s\n" "$SRC_NAME"
}

MAIN() {
	if [[ $EUID -ne 0 ]]; then
		command -v sudo >/dev/null || {
			print "Run as root or install sudo.\n" >&2
			exit 1
		}
		SUDO=sudo
	else
		SUDO=""
	fi

	tmp=$(mktemp -d)
	trap 'rm -rf $tmp' EXIT
	
	parse "$@" && find_files && install_vim && install_man && install_completions && install_bin
}

if [[ ${BASH_SOURCE[0]:-$0} == "$0" ]]; then
	MAIN "$@"
fi
