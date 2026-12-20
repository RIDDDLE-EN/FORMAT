# A beginner's guide to Bash and maintainable shell programs

This guide introduces the Bash concepts used by `format`. You do not need to know Bash before reading it. The examples are small enough to run in a terminal.

## 1. What is Bash?

A *shell* is a program that reads commands and starts other programs. Bash means **Bourne Again SHell**. It is both an interactive command interpreter and a scripting language. A Bash script is a text file containing commands that Bash executes from top to bottom.

A terminal is the window or interface where you type commands. The terminal itself is not Bash; it starts a shell, and that shell may be Bash or another program.

Check which shell is running:

```bash
printf 'Current shell: %s\n' "$SHELL"
bash --version
```

`$SHELL` usually describes the user's login shell. `bash --version` reports the Bash program installed on the machine.

## 2. Your first Bash script

Create `hello.sh`:

```bash
#!/usr/bin/env bash

printf 'Hello, world!\n'
```

The first line is the **shebang**. When the file is executed directly, the operating system uses it to choose the interpreter. `/usr/bin/env bash` locates Bash through `PATH`, which is more flexible than assuming it always lives at `/bin/bash`.

Run the script in either of two ways:

```bash
bash hello.sh
chmod +x hello.sh
./hello.sh
```

`chmod +x` adds the executable permission. The `./` means “run the file in this directory.” A command without a slash is normally searched for in directories listed in `PATH`.

## 3. Variables and quoting

Assign a value without spaces around `=`:

```bash
project='format'
printf 'Project: %s\n' "$project"
```

Use `"$variable"` when passing a value to a command. Double quotes prevent spaces and wildcard characters inside the value from being interpreted as separate arguments or filename patterns.

```bash
file='report for Monday.txt'
wc -l -- "$file"
```

Avoid this form:

```bash
wc -l $file
```

Without quotes, the shell can split the filename into multiple arguments. Shell scripts should quote variables by default.

Single quotes preserve text literally. Double quotes still expand variables and command substitutions:

```bash
printf '%s\n' '$HOME'  # prints the literal characters $HOME
printf '%s\n' "$HOME"  # prints the user's home directory
```

## 4. Arguments and arrays

Arguments are values passed to a script:

```bash
#!/usr/bin/env bash

printf 'Script name: %s\n' "$0"
printf 'First argument: %s\n' "${1:-not supplied}"
printf 'Argument count: %d\n' "$#"
```

The important special parameters are:

| Parameter | Meaning |
| --- | --- |
| `$0` | Script name or invocation path. |
| `$1`, `$2`, ... | Positional arguments. |
| `$#` | Number of positional arguments. |
| `"$@"` | All arguments, preserving each argument boundary. |
| `$?` | Exit status of the previous command. |

Use `"$@"` when forwarding arguments to another command:

```bash
some_command "$@"
```

An array stores multiple values as separate elements:

```bash
files=('one file.txt' 'two.txt' 'three.txt')
printf '%s\n' "${files[@]}"
printf 'There are %d files\n' "${#files[@]}"
```

Prefer arrays over building a space-separated string of filenames.

## 5. Conditions and loops

An `if` statement runs commands depending on whether a test succeeds:

```bash
if [[ -r $file ]]; then
    printf 'The file can be read.\n'
else
    printf 'The file is missing or unreadable.\n' >&2
fi
```

`[[ ... ]]` is Bash's conditional expression. It supports string tests, file tests, and pattern/regular-expression matching.

A `for` loop iterates over a list:

```bash
for file in *.txt; do
    [[ -e $file ]] || continue
    printf 'Found: %s\n' "$file"
done
```

A `while` loop is useful for reading files line by line:

```bash
while IFS= read -r line || [[ -n $line ]]; do
    printf 'Line: %s\n' "$line"
done < input.txt
```

`IFS=` prevents trimming whitespace, and `-r` prevents backslash interpretation. The extra condition handles a final line that does not end with a newline.

## 6. Functions and program structure

A function gives a useful name to a group of commands:

```bash
print_error() {
    printf 'error: %s\n' "$*" >&2
}

require_file() {
    local path=$1
    [[ -r $path && -f $path ]] || {
        print_error "cannot read $path"
        return 1
    }
}
```

Use `local` for function variables so they do not unintentionally change global state. A function returns a status code, not a general-purpose string. Use `printf` to print data and command substitution to capture it:

```bash
count=$(wc -l < "$file")
```

A maintainable script generally has a clear entry point and functions with one responsibility. `bin/format` is deliberately small: it locates and loads modules, then calls `format_main`. Argument parsing, extraction, rendering, and shared helpers live in separate files under `lib/format/`.

## 7. Exit codes, output streams, and errors

By convention, exit code `0` means success and a non-zero value means failure. Check a command's result rather than assuming it worked:

```bash
if grep -E -- "$pattern" "$file" > matches.txt; then
    printf 'Matches found.\n'
else
    status=$?
    if ((status == 1)); then
        printf 'No lines matched.\n'
    else
        printf 'The regular expression or input could not be processed.\n' >&2
        exit "$status"
    fi
fi
```

For `grep`, status `1` means no match; status greater than `1` signals an error. This distinction matters in `format`.

Standard output (`stdout`) is for results. Standard error (`stderr`) is for diagnostics. Redirect them independently:

```bash
program > result.txt
program 2> errors.txt
program > result.txt 2> errors.txt
```

Use `>&2` to send a message to standard error.

## 8. Temporary files and cleanup

Temporary files should not clutter the working directory or a user's home folder:

```bash
tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT
```

`mktemp -d` creates a unique directory. `trap` registers cleanup when the script exits. Quote the path and use `--` when passing it to commands that support it.

Do not create predictable temporary names such as `/tmp/my-script.tmp`; another process could already own that path.

## 9. External commands and dependencies

Bash has built-in commands, but scripts often combine small Unix utilities. `format` uses:

- `grep -E` to select lines by extended regular expression.
- `paste` to combine extracted fields.
- `awk` to calculate display widths and render aligned columns.
- `wc`, `mktemp`, `chmod`, and `readlink` for common file and process tasks.

A program should document non-shell dependencies and check for required tools before using them. Avoid adding a large dependency for something a small standard utility can do.

## 10. Linting and tests

Syntax checking catches parsing errors:

```bash
bash -n bin/format
```

ShellCheck looks for common shell mistakes:

```bash
shellcheck -x bin/format lib/format/*.sh
```

Tests verify behavior, not just syntax. `tests/test_format.sh` invokes the program with normal and invalid inputs, checks expected output, and verifies exit statuses. The other tests exercise Bash completion and Vim syntax detection.

Run the full suite:

```bash
make test
make lint
```

A good test checks both successful and failing cases. Include paths with spaces, files that do not exist, empty matches, invalid regexes, and boundary conditions.

## 11. A note about `set -e`

You may see scripts start with:

```bash
set -Eeuo pipefail
```

These options can be useful:

- `-e` exits for many unhandled command failures.
- `-u` reports use of unset variables.
- `pipefail` makes a pipeline fail if any command in it fails.
- `-E` lets `ERR` traps be inherited in more contexts.

However, `set -e` has exceptions in tests, conditionals, and pipelines. Do not rely on it as your only error handling. Check important statuses explicitly, as `format` does for `grep`.

## 12. A practical checklist

Before calling a Bash script finished, ask:

1. Does it have a correct shebang and executable permission?
2. Are variables and arguments quoted?
3. Are functions small and named after what they do?
4. Are errors written to `stderr` with non-zero exit codes?
5. Are temporary files cleaned up?
6. Are external commands documented and checked?
7. Does `bash -n` pass?
8. Does ShellCheck pass?
9. Are both success and failure cases tested?
10. Does the README explain how to install, run, test, and uninstall it?
