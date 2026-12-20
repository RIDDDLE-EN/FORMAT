#!/usr/bin/env bash

set -Eeuo pipefail

ROOT=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${1:-}
DEB_DIR=${2:-$ROOT/dist}
SITE_DIR=${3:-$ROOT/site}
KEY_FILE=${APT_PUBLIC_KEY_FILE:-$ROOT/apt/format-archive-key.asc}

[[ -n $VERSION ]] || { printf 'Usage: %s VERSION [DEB-DIR] [SITE-DIR]\n' "$0" >&2; exit 2; }
[[ -s $KEY_FILE ]] || {
    printf 'APT public key is missing: %s\nSee docs/releasing.md to create the signing key.\n' "$KEY_FILE" >&2
    exit 2
}
command -v dpkg-scanpackages >/dev/null 2>&1 || { printf 'dpkg-scanpackages is required (install dpkg-dev).\n' >&2; exit 2; }
command -v gpg >/dev/null 2>&1 || { printf 'gpg is required.\n' >&2; exit 2; }

rm -rf -- "$SITE_DIR"
mkdir -p -- "$SITE_DIR/pool/main/f/format" "$SITE_DIR/dists/stable/main"
install -m 644 "$KEY_FILE" "$SITE_DIR/format-archive-key.asc"
install -m 644 "$ROOT/apt/install.sh" "$SITE_DIR/install.sh"
install -m 644 "$ROOT/apt/index.html" "$SITE_DIR/index.html"

shopt -s nullglob
packages=("$DEB_DIR"/format_*_all.deb)
((${#packages[@]} > 0)) || { printf 'No format_*.deb packages found in %s\n' "$DEB_DIR" >&2; exit 2; }
for package in "${packages[@]}"; do
    install -m 644 "$package" "$SITE_DIR/pool/main/f/format/"
done

for architecture in amd64 arm64 armhf i386; do
    index_rel=dists/stable/main/binary-$architecture
    index_dir="$SITE_DIR/$index_rel"
    mkdir -p -- "$index_dir"
    (
        cd -- "$SITE_DIR"
        dpkg-scanpackages pool /dev/null > "$index_rel/Packages"
    )
    gzip -9n -c "$index_dir/Packages" > "$index_dir/Packages.gz"
done

release_dir=$SITE_DIR/dists/stable
{
    printf 'Origin: FORMAT\n'
    printf 'Label: FORMAT\n'
    printf 'Suite: stable\n'
    printf 'Codename: stable\n'
    printf 'Version: %s\n' "$VERSION"
    printf 'Architectures: amd64 arm64 armhf i386\n'
    printf 'Components: main\n'
    printf 'Description: Signed APT repository for the FORMAT command\n'
    printf 'Date: %s\n' "$(date -Ru)"
    printf 'SHA256:\n'
    while IFS= read -r -d '' file; do
        hash=$(sha256sum "$file")
        hash=${hash%% *}
        size=$(wc -c < "$file")
        relative=${file#"$release_dir"/}
        printf ' %s %16s %s\n' "$hash" "$size" "$relative"
    done < <(find "$release_dir/main" -type f -print0 | sort -z)
} > "$release_dir/Release"

fingerprint=${APT_SIGNING_KEY_ID:-$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1 == "fpr" { print $10; exit }')}
[[ -n $fingerprint ]] || { printf 'No GPG secret key available for signing.\n' >&2; exit 2; }
gpg --batch --yes --pinentry-mode loopback --passphrase "${APT_SIGNING_PASSPHRASE:-}" \
    --local-user "$fingerprint" --clearsign \
    --output "$release_dir/InRelease" "$release_dir/Release"
gpg --batch --yes --pinentry-mode loopback --passphrase "${APT_SIGNING_PASSPHRASE:-}" \
    --local-user "$fingerprint" --armor --detach-sign \
    --output "$release_dir/Release.gpg" "$release_dir/Release"

printf 'Created signed APT repository in %s (version %s)\n' "$SITE_DIR" "$VERSION"
