#!/usr/bin/env bash

set -Eeuo pipefail

REPOSITORY=${FORMAT_APT_REPOSITORY:-https://ridddle-en.github.io/FORMAT}
KEY_URL=$REPOSITORY/format-archive-key.asc
KEYRING=/usr/share/keyrings/format-archive-keyring.gpg
SOURCE_FILE=/etc/apt/sources.list.d/format.sources
TEMP_DIR=$(mktemp -d)
trap 'rm -rf -- "$TEMP_DIR"' EXIT

if ((EUID != 0)); then
    printf 'Run this installer with sudo, for example: curl -fsSL %s/install.sh | sudo bash\n' "$REPOSITORY" >&2
    exit 1
fi

command -v curl >/dev/null 2>&1 || {
    printf 'curl is required to install format. Install curl and run this command again.\n' >&2
    exit 1
}
command -v apt-get >/dev/null 2>&1 || {
    printf 'This installer supports Debian and Ubuntu systems with apt-get.\n' >&2
    exit 1
}

if ! command -v gpg >/dev/null 2>&1; then
    apt-get update
    apt-get install -y gnupg
fi

curl --fail --silent --show-error --location "$KEY_URL" -o "$TEMP_DIR/format-archive-key.asc"
gpg --batch --dearmor --yes --output "$TEMP_DIR/format-archive-keyring.gpg" \
    "$TEMP_DIR/format-archive-key.asc"
install -D -m 0644 "$TEMP_DIR/format-archive-keyring.gpg" "$KEYRING"

cat > "$TEMP_DIR/format.sources" <<SOURCES
Types: deb
URIs: $REPOSITORY
Suites: stable
Components: main
Signed-By: $KEYRING
SOURCES
install -D -m 0644 "$TEMP_DIR/format.sources" "$SOURCE_FILE"

apt-get update
apt-get install -y format

hash -r
printf '\nformat is installed. Try: format --help\n'
