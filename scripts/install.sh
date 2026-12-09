#!/usr/bin/env bash

if [[ $EUID -ne 0 ]]; then
	command -v sudo  >/dev/null || { 
		printf "Run as root or install sudo.\n" >&2 
		exit 1
	}
	SUDO=sudo
else
	SUDO=""
fi

find_project_root() {
	local dir
	dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

	while [[ "$dir" != "/" ]]; do
		if [[ -d "$dir/src" ]]; then 
			printf "%s\n" "$dir"
			return 0
		fi
		dir=$(dirname -- "$dir")
	done

	return 1
}

install_vim_plugin() {
	local VIM_SITE=/usr/share/vim/vimfiles

	if [[ -d "$WD/vim" ]]; then
		$SUDO mkdir -p "$VIM_SITE/{ftdetect,syntax,ftplugin}"
		[[ -d "$WD/vim/ftdetect" ]] && $SUDO install -m 644 "$WD"/vim/ftdetect/* "$VIM_SITE/ftdetect/"
		[[ -d "$WD/vim/syntax" ]] && $SUDO install -m 644 "$WD"/vim/syntax/* "$VIM_SITE/syntax/"
		[[ -d "$WD/vim/ftplugin" ]] && $SUDO install -m 644 "$WD"/vim/ftplugin/* "$VIM_SITE/ftplugin/"
	fi
}

WD=$(locate --regex '/FORMAT$' 2>/dev/null | head -n 1 )

if [[ -z "${WD:-}" ]] || [[ ! -d "$WD/src" ]]; then
	WD=$(find_project_root) || {
		printf "Could not locate FORMAT project directory.\n" >&2
		exit 1
	}
fi

print_usage() {
	printf "USAGE: ./install.sh [<src-file>] <version> (e.g ./install.sh %s v1.2.3)\n" "$SRC" >&2
	exit 1
}

if [[ "$#" -eq 0 ]]; then
	print_usage
elif [[ "$#" -eq 1 ]]; then
	for file in "$WD"/src/*; do
		[[ -e "$file" ]] || continue
		if file -b "$file" | grep "Bourne-Again shell script|shell script"; then
			SRC=$file
			break
		fi
	done
	[[ -n "$SRC" ]] || {
		printf "No source script found in '%s/src' .\n" "$WD" >&2
		exit 1
	}
	VERSION=${1#v}
else
	SRC=$1
	VERSION=${2#v}
fi

[[ -e "$SRC" ]] || {
	printf "File (%s) does not exist.\n" "$SRC" >&2
	exit 1
}

#[[ -x "$SRC" ]] || { printf "File(%s) provided does not exist or is not an executable\n" "$SRC"; exit 1; }

SRC_NAME=$(basename "$SRC")
SRC_PATH="$WD/src/$SRC_NAME"
[[ -e "$SRC_PATH" ]] || SRC_PATH="$SRC"

VERSION_RE='[0-9]+\.[0-9]+\.[0-9]+([.+~-][0-9A-Za-z.]+)?$'
[[ $VERSION =~ ^$VERSION_RE ]] || { 
	printf "bad version '%s'\n" "$VERSION" >&2
	exit 1 
}

tmp=$(mktemp -d)
trap 'rm -rf $tmp' EXIT

BIN=/usr/bin
COMPLETION=/usr/share/bash-completion/completions

if ! command -v shc >/dev/null; then
	printf "shc is needed but is not installed on this system\n"
	read -r -p "Do you want to install shc? (yes/no) > "

	if [[ "${REPLY^^}" =~ ^(Y|YES)$ ]]; then
		command -v apt-get >/dev/null || { 
			printf "This installer needs apt (Debian, Ubuntu, Raspberry Pi OS, Kali, ...).\n" >&2
			exit 1
		}

		$SUDO apt-get update -qq &>/dev/null &&
			$SUDO apt-get install -y -qq shc &>/dev/null || {
			printf "Error during installation. EXITING...\n" >&2
			exit 1
		}
	else 
		printf "Not installing shc\nNot installing %s.\n" "$SRC_NAME"
		exit 0
	fi
fi


$SUDO shc -r -f "$SRC_PATH" -o "$tmp/${SRC_NAME}_$VERSION"
TEST_PATH=./tests/test_format.sh
printf "Testing %s Binary\n" "$SRC_NAME"

if "$TEST_PATH" "$SRC_PATH" >/dev/null ; then 
	printf "PASSED ALL THE TESTS\n"
else
	printf "FIX THIS FIRST\n"
	exit 1
fi

for file in "$BIN/${SRC_NAME}"*; do
	if [[ -h $file ]]; then 
		echo "Removing $file" 
		$SUDO rm "$file" 
	fi
done


$SUDO install -m 555 "$tmp/${SRC_NAME}_$VERSION" "$BIN/${SRC_NAME}_$VERSION"
if [[ -d "$WD/completions" ]] && compgen -G "$WD/completions/*" >/dev/null; then
	$SUDO mkdir -p "$COMPLETION/"
	$SUDO install -m 644 "$WD"/completions/* "$COMPLETION/"
	. "${COMPLETION}"/format.bash
fi

$SUDO ln -sf "$BIN/${SRC_NAME}_$VERSION" "$BIN/${SRC_NAME}"

install_vim_plugin
printf "DONE INSTALLING\n\n"
printf "%s --help:\n" "$SRC_NAME"
"$SRC_NAME" --help
