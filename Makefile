SHELL := /usr/bin/env bash
VERSION ?= 0.1.1
PREFIX ?= /usr/local
DESTDIR ?=

SHELL_FILES := completions/format.bash bin/format bin/format-test-input bin/format-test-input.mismatch \
               bin/format-test-regex lib/format/common.sh lib/format/arguments.sh \
               lib/format/fields.sh lib/format/output.sh scripts/install.sh \
               scripts/uninstall.sh scripts/build-deb.sh apt/install.sh apt/publish-repo.sh \
               tests/test_format.sh tests/test_completion.sh tests/test_vim.sh tests/test_package.sh

.PHONY: all syntax lint test test-package deb install uninstall clean

all: test

syntax:
	@set -e; for file in $(SHELL_FILES); do bash -n "$$file"; done
	@echo "Bash syntax checks passed."

lint: syntax
	@if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck -x -s bash -S warning -e SC2312 $(SHELL_FILES); \
	else \
		echo "ShellCheck is not installed; syntax checks completed (CI installs ShellCheck)."; \
	fi

test: syntax
	@tests/test_format.sh bin/format
	@tests/test_completion.sh
	@tests/test_vim.sh

deb:
	@scripts/build-deb.sh "$(VERSION)" dist

test-package: deb
	@tests/test_package.sh "$(abspath dist/format_$(VERSION)_all.deb)"

install:
	@VERSION="$(VERSION)" PREFIX="$(PREFIX)" DESTDIR="$(DESTDIR)" scripts/install.sh

uninstall:
	@PREFIX="$(PREFIX)" DESTDIR="$(DESTDIR)" scripts/uninstall.sh

clean:
	rm -rf -- build dist site
