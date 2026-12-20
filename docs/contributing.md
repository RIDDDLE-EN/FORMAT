# Contributing, Git, GitHub, and CI/CD

This document explains a simple workflow for developing `format`. The commands assume Git and Bash are installed and that you have permission to push to the repository.

## 1. What Git and GitHub do

**Git** is a version-control program. It records snapshots of source files called commits and lets developers compare, branch, and merge work. Git works locally; it does not require GitHub.

**GitHub** hosts Git repositories and adds collaboration features such as pull requests, issues, code review, and Actions. Git is the tool; GitHub is one service that hosts Git repositories.

A few useful terms:

- **Repository (repo):** the project files and their version history.
- **Working tree:** the files currently checked out on your computer.
- **Commit:** a named snapshot of changes.
- **Branch:** a movable line of development, often used for one feature or fix.
- **Remote:** another copy of a repository, often hosted on GitHub.
- **Pull request (PR):** a request to review and merge a branch into another branch.
- **Tag:** a name attached to a specific commit, commonly used for releases.

## 2. Clone and inspect the project

```bash
git clone git@github.com:RIDDDLE-EN/FORMAT.git
cd FORMAT

git status
git branch --all
git log --oneline --decorate -10
```

Use the HTTPS clone URL instead of SSH if you have not configured an SSH key:

```bash
git clone https://github.com/RIDDDLE-EN/FORMAT.git
```

## 3. Make a feature branch

Avoid doing routine feature work directly on the release branch:

```bash
git switch main
git pull --ff-only
git switch -c feature/better-output
```

If the repository uses `master` instead of `main`, substitute that branch name. A branch name should briefly describe the task.

## 4. Make changes and inspect the diff

Edit the smallest number of files needed. Then check what changed:

```bash
git status --short
git diff
git diff --check
```

`git diff --check` catches common whitespace errors. Review the diff before committing; never assume every generated or temporary file belongs in Git.

## 5. Run local checks

```bash
make test
make lint
make deb VERSION=0.1.1
```

The tests run the actual Bash command. They also test completion and Vim highlighting. `make lint` uses ShellCheck when it is installed; the CI workflow installs it and runs lint as a required check.

Do not commit generated `dist/`, `build/`, or `site/` output. They are ignored by `.gitignore`.

## 6. Commit and push

```bash
git add README.md docs/ lib/format/ tests/
git commit -m "Improve field extraction and documentation"
git push -u origin feature/better-output
```

A useful commit message says what changed. Prefer several focused commits over one very large commit that mixes unrelated changes.

## 7. Open a pull request

On GitHub, open a pull request from `feature/better-output` into the repository's default branch. Describe:

- What behavior changed.
- Why the change was needed.
- How it was tested.
- Any compatibility or upgrade notes.

The CI workflow runs on pushes and pull requests. Review its status before merging. A passing CI check does not replace code review; it confirms only the automated checks that were configured.

## 8. What CI and CD mean

**Continuous Integration (CI)** automatically checks contributions. In this repository, CI checks Bash syntax, ShellCheck, command behavior, completion, Vim syntax, and Debian package construction.

**Continuous Delivery/Deployment (CD)** automates producing and publishing a release after changes are accepted. The release workflow runs for version tags, builds the `.deb`, creates a GitHub Release, and publishes the signed APT repository through GitHub Pages.

The main automation files are:

```text
.github/workflows/ci.yml       # Pull request and branch checks
.github/workflows/release.yml  # Tagged releases and APT publishing
```

The workflows are definitions; they start running only after they are committed to the actual GitHub repository and GitHub Actions is enabled.

## 9. Release workflow overview

A maintainer creates a version tag such as `v0.1.1` after tests pass. The release workflow:

1. Checks out the tagged source.
2. Runs lint and tests.
3. Builds `format_0.1.1_all.deb`.
4. Imports the dedicated APT signing key from a GitHub Actions secret.
5. Generates Debian package indexes and signed `InRelease` / `Release.gpg` metadata.
6. Creates a GitHub Release and uploads the `.deb`.
7. Publishes the static repository through GitHub Pages.

The signing key must be configured before the first release. Follow [releasing.md](releasing.md).

## 10. Useful Git commands

```bash
git status                       # working tree status
git diff                         # unstaged changes
git diff --staged                # staged changes
git add path/to/file             # stage selected changes
git restore path/to/file         # discard unstaged edits to a file
git log --oneline --graph --all  # compact history
git switch -c feature/name       # create and switch branch
git fetch --all --prune          # update remote-tracking branches
git pull --ff-only               # update current branch safely
git tag --list                   # list local tags
```

Be careful with destructive commands such as `git reset --hard` and `git clean -fd`: they can permanently remove uncommitted work.
