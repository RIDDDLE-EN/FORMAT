VERSION ?= 0.0.0-dev
.PHONY: lint test install uninstall

lint:
	shellcheck -x -S style -e SC2312 src/format scripts/install.sh completions/format.bash
	shellcheck -x -S warning src/format scripts/install.sh completions/format.bash
test:
	test/run.sh
install:
	scripts/install.sh v1.0.0
uninstall:
	scripts/uninstall.sh
