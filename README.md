# format

`format` is a small Bash command for turning a mixed text file into ordered fields. It is intentionally similar to an over-engineered `paste`: each regular expression selects one field, and the selected lines are joined into a readable table.

The project is also a learning example. Its source is divided into small Bash modules, the tests run without a third-party test framework, and the GitHub Actions workflows demonstrate continuous integration and tagged releases.

## Quick start

From a source checkout:

```bash
make test
/usr/bin/format --show-fields --nocolor --output=1 share/examples/input-file share/examples/regex-file
```

Example output:

```text
distro  version  date
     1  Fedora  40       2024-04-23
     2  Debian  24.04    2023-06-10
     3  Ubuntu  12       2024-04-25
```

Try a deliberately uneven input with:

```bash
/usr/bin/format share/examples/input-file.mismatch share/examples/regex-file
/usr/bin/format --ignore --show-fields --output=1 \
  share/examples/input-file.mismatch share/examples/regex-file
```

## Install

### Debian and Ubuntu (APT)

Once the repository's APT signing key and GitHub Pages release workflow have been configured, install with one command:

```bash
curl -fsSL https://ridddle-en.github.io/FORMAT/install.sh | sudo bash
```

This adds a `Signed-By` APT source, downloads the repository's public key, runs `apt-get update`, and installs the `format` package. The `.deb` is architecture-independent; the APT repository's `InRelease` and `Release.gpg` metadata are GPG-signed. Setup instructions are in [docs/releasing.md](docs/releasing.md).

### Install from a checkout

```bash
make test
sudo make install VERSION=0.1.1
```

The default prefix is `/usr/local`. To stage an install without modifying the machine:

```bash
make install PREFIX=/usr DESTDIR="$PWD/build/root" VERSION=0.1.1
```

To remove a local-prefix installation:

```bash
sudo make uninstall
```

### Build a Debian package locally

```bash
make deb VERSION=0.1.1
```

The package is written to `dist/format_0.1.1_all.deb`.

## Usage

```text
format [OPTIONS] INPUT-FILE REGEX-FILE
```

| Option | Description |
| --- | --- |
| `-h`, `--help` | Show help. |
| `-V`, `--version` | Show the installed version. |
| `-i`, `--ignore` | Allow fields to have different match counts. Empty fields are also allowed with a warning. |
| `-o`, `--output FILE` | Write to a file; defaults to `output.tsv`. |
| `--output=1` | Render to standard output. |
| `-a`, `--append` | Append instead of replacing the output file. |
| `-f`, `--fields[=PATTERN]` | Also write individual field files using declared names; unnamed fields use `field_1`, `field_2`, etc. |
| `-s`, `--serial` | Put each field on its own line and join its values with tabs, like `paste -s`. |
| `-S`, `--show-fields` | Add field names as headers. |
| `-C`, `--nocolor` | Disable ANSI colors in standard-output mode. |

For numbered filenames, provide one integer conversion:

```bash
format --fields=field_%04d.txt input.txt regex.re
```

This creates `field_0001.txt`, `field_0002.txt`, and so on. A custom pattern overrides the field names. Without a custom pattern, `--fields` uses each declared field name as its filename; unnamed expressions use `field_1`, `field_2`, etc.

### Regex file

A regex file contains one GNU `grep -E` expression per field. Blank lines and lines starting with `#` are ignored. A shebang is therefore allowed as the first line. A field may be named inline or use a YAML-like indented value:

```text
#!/usr/bin/env format
# Inline declaration
distro: ^(Debian|Fedora|Ubuntu)$

# Multiline declaration
version:
  ^[0-9]+(\.[0-9]+)?$

# A tab or spaces may separate the colon and inline expression
date:	^[0-9]{4}-[0-9]{2}-[0-9]{2}$
```

A declaration has the form `name: REGULAR-EXPRESSION`, or `name:` followed by one more-indented line containing the expression. Spaces or tabs may follow the colon. Field names must be unique. Duplicate explicit names—and collisions with generated names such as `field_2`—are rejected. Names use letters, digits, underscores, and hyphens, and begin with a letter or underscore. Unnamed expressions get positional labels such as `field_1`.

The Vim plugin highlights field names and separators, applies regex highlighting to both inline and indented expressions, and marks every duplicate declaration as an error. Duplicate highlighting updates when the file is edited.

Each expression runs independently against the complete input file. Matches preserve input order. Unless `--ignore` is used, every field must match at least one line and every field must have exactly the same number of matches. A missing match is reported explicitly; unequal counts produce a field-by-field count report.

### Built-in example data

After installation, example files live in `/usr/share/format/examples`, not in a user's home directory. These commands print their full paths so that the files can be passed directly to `format`:

```bash
format /usr/share/format/examples/test-input.mismatch /usr/share/format/examples/test-regex
format --ignore /usr/share/format/examples/test-input.mismatch /usr/share/format/examples/test-regex
```

From a checkout, use the paths under `share/examples/` or the matching helper commands under `bin/`.

## Project layout

```text
bin/                    Executable entry point and example-path helpers
lib/format/             Bash modules: arguments, extraction, rendering, utilities
share/examples/         Small, readable demonstration fixtures
completions/            Bash tab completion
vim/                    Vim filetype detection, ftplugin, syntax highlighting
man/                    Manual page source
scripts/                Local installation and Debian package build
apt/                    Signed APT repository bootstrap/publishing scripts
packaging/              Package metadata and build support
tests/                  Integration, completion, and Vim tests
.github/workflows/      CI and tagged-release automation
docs/                   Learning and maintenance notes
```

## Development

```bash
make test       # Bash syntax, command behavior, completion, Vim syntax
make lint       # ShellCheck when installed, plus Bash syntax checks
make deb        # Build an architecture-independent Debian package
make test-package VERSION=0.1.1  # Test the .deb and verify signed APT metadata
```

Read [docs/bash-guide.md](docs/bash-guide.md) for a beginner-friendly Bash walkthrough and [docs/contributing.md](docs/contributing.md) for Git, GitHub, testing, and CI/CD.

## License

No license has been selected for this repository yet. Until one is added, do not assume the code is available for redistribution or reuse under an open-source license.
