# Release and signed APT repository setup

The repository contains a release workflow and scripts for publishing the `format` Debian package through GitHub Pages. The workflow is ready to run after one-time GitHub and GPG setup. This setup requires access to the GitHub repository and should be performed by a maintainer.

## 1. How the APT trust model works

The `.deb` package is architecture-independent. The APT repository contains package index files and a `Release` file with SHA-256 checksums. The maintainer's GPG key signs the repository metadata, producing `InRelease` and `Release.gpg`.

APT verifies the signature using the public key installed under `/usr/share/keyrings/format-archive-keyring.gpg`. The source file uses `Signed-By`, so the key is trusted for this repository rather than being added to APT's global trusted-key set.

This is a signed APT repository: the package checksums are authenticated through signed repository metadata. `dpkg-deb` itself does not add a standalone GPG signature to the `.deb` file.

## 2. Create a dedicated signing key

Do not use a personal everyday GPG key. Create a dedicated key used only to sign this repository:

```bash
gpg --quick-generate-key 'FORMAT APT Archive' rsa3072 sign 2y
```

List secret keys and copy the full fingerprint of the new key:

```bash
gpg --list-secret-keys --keyid-format LONG
```

Export the public key into the repository:

```bash
FINGERPRINT='PASTE_FULL_FINGERPRINT_HERE'
gpg --armor --export "$FINGERPRINT" > apt/format-archive-key.asc
```

Commit the public key. It is not secret and is the key users will download when installing the package.

Export the private key directly into a GitHub Actions secret. Do not save it in the project tree or commit it:

```bash
gpg --armor --export-secret-keys "$FINGERPRINT" | gh secret set APT_SIGNING_KEY
```

The `gh` command is GitHub CLI. Authenticate it against the correct repository first:

```bash
gh auth login
gh repo set-default RIDDDLE-EN/FORMAT
```

The release script can infer the fingerprint when exactly one suitable secret key is imported. An optional `APT_SIGNING_KEY_ID` variable can select a particular key when more than one key is imported.

If you protect the private key with a passphrase, also save that passphrase as a GitHub Actions secret named `APT_SIGNING_PASSPHRASE`. The workflow passes it to GPG in loopback mode when it signs repository metadata. If you do not use a passphrase, the private key is still protected by GitHub's encrypted Actions secret storage; restrict repository administration and rotate the key if the secret is exposed.

## 3. Configure GitHub Pages

In the GitHub repository:

1. Open **Settings → Pages**.
2. Under **Build and deployment**, set the source to **GitHub Actions**.
3. Under **Settings → Actions → General**, allow GitHub Actions to create releases and deploy Pages using the repository token, or grant the workflow the permissions shown in `release.yml`.
4. Add the `APT_SIGNING_KEY` Actions secret. Add `APT_SIGNING_PASSPHRASE` only if the signing key is passphrase-protected.
5. Commit `apt/format-archive-key.asc` before creating a release.

The configured Pages URL is:

```text
https://ridddle-en.github.io/FORMAT/
```

If the repository is renamed or the owner changes, update the URL in `apt/install.sh`, `apt/index.html`, and the README.

## 4. Create a release

Run all checks and build the package locally first:

```bash
make test
make lint
make deb VERSION=0.1.1
```

Then create and push a version tag:

```bash
git switch main
git pull --ff-only
git tag -a v0.1.1 -m 'Release v0.1.1'
git push origin v0.1.1
```

Use the repository's actual default branch name if it is not `main`. Tags should be immutable release identifiers; do not move an existing published tag to a different commit.

The `release.yml` workflow builds the package, signs and publishes the APT repository, and creates a GitHub Release. The job fails rather than publishing unsigned metadata if the signing secret or public key is missing.

## 5. One-line install

After a successful Pages deployment, Debian/Ubuntu users can run:

```bash
curl -fsSL https://ridddle-en.github.io/FORMAT/install.sh | sudo bash
```

The installer downloads the public key from the same Pages origin, installs it as a dedicated APT keyring, creates `/etc/apt/sources.list.d/format.sources`, updates APT, and installs the `format` package.

The command requires `curl`, `sudo`, `gpg`, and an APT-based Debian/Ubuntu system. The installer installs `gnupg` with APT if the `gpg` command is missing.

## 6. Test the repository before publishing a tag

You can generate a local test repository using a signing key already available in your GPG keyring:

```bash
make deb VERSION=0.1.1
# Import or select your test signing key, then:
APT_SIGNING_KEY_ID='YOUR_FINGERPRINT' apt/publish-repo.sh 0.1.1 dist site
```

Inspect the package and repository files:

```bash
dpkg-deb --info dist/format_0.1.1_all.deb
find site -maxdepth 5 -type f -print | sort
gpg --verify site/dists/stable/Release.gpg site/dists/stable/Release
```

You can also validate an `InRelease` signature:

```bash
gpg --verify site/dists/stable/InRelease
```

A real client-side APT test should be performed in a disposable Debian or Ubuntu virtual machine/container. Do not add an unverified test key to a production machine's global trusted keyring.

## 7. Key rotation and recovery

Keep a secure offline backup of the private signing key. Before expiry, create a replacement key, commit its public key, update the GitHub Actions secret, and publish metadata signed by the new key using a carefully planned transition. Existing clients trust the key already installed on their systems; changing the repository key without a transition can make updates fail. If the key is compromised, stop releases and publish clear rotation instructions before resuming.
