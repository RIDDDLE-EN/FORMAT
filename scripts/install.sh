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
	VIM_FTDETECT=$ROOT/vim/ftdetect
	VIM_SYNTAX=$ROOT/vim/syntax
	VIM_FTPLUGIN=$ROOT/vim/plugin
	MAN_PATH=$ROOT/man/format.1
	TESTS_PATH=$ROOT/tests/test_format.sh
}

exec_and_not_empty() {
	for file in "$@"; do
		if [[ -x "$file" ]] && file -b "$file" | grep "empty"; then
			die "The file provided is either (doesn't exist, is not an executable or is empty)"
		fi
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
	

install_bin() {
	BIN=/usr/bin
	WORK_INSTALL_BIN="$tmp/install_bin"
	mkdir -p "$WORK_INSTALL_BIN"
	exec_and_not_empty "$SRC_PATH" "$TESTS_PATH"

	files=("SRC" "TEST")
	i=0
	for file in "$SRC_PATH" "$TESTS_PATH"; do
		work_file="$WORK_INSTALL_BIN"/"${files[i]}"
		cat "$file" > "$work_file"
		chmod 755 "$work_file"
		exec_and_not_empty "$work_file"
		(( i++ ))
	done
	WI_SRC="$WORK_INSTALL_BIN"/SRC
	WI_TEST="$WORK_INSTALL_BIN"/TEST
	WI_BIN="$WORK_INSTALL_BIN"/"${SRC_NAME}_$VERSION"

	cd "$WORK_INSTALL_BIN" || die "cannot enter the working dir" 

	shell_check

	$SUDO shc -rf "$WI_SRC" -o "$WI_BIN" || die "Error when generating the binary"
	test_binary

	for file in "$WI_BIN/${SRC_NAME}"*; do
		if [[ -h $file ]]; then
			echo "Removing $file"
			$SUDO rm -rf "$file"
		fi
	done

	$SUDO install -m 555 "$WI_BIN" "$BIN/${SRC_NAME}_$VERSION" || die "could not install the binary"
	$SUDO ln -sf "$BIN/${SRC_NAME}_$VERSION" "$BIN/${SRC_NAME}" || die "Could not create a symlink"
	echo "DONE INSTALLING"
	"$SRC_NAME" --help || die "Final command is not working"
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
	
	parse "$@"
	find_files
	install_bin
}

if [[ ${BASH_SOURCE[0]:-$0} == "$0" ]]; then
	MAIN "$@"
fi
