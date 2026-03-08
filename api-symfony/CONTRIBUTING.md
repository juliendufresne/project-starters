# Contributing to php-api-starter

Thank you for contributing to **php-api-starter** — the Symfony API starter kit.
This guide covers everything you need to get your changes reviewed and merged
without maintainer feedback on avoidable style or tooling issues.

## Prerequisites

Before you begin, ensure the following tools are installed:

| Tool   | Purpose                                        |
| ------ | ---------------------------------------------- |
| Docker | Runs the dev-tools image and app containers    |
| Git    | Version control                                |
| Make   | Task runner — entry point for all dev commands |

## Development environment

All linting, testing, and formatting runs inside the **dev-tools Docker image**
(`templates/ops/docker/dev-tools/Dockerfile`, tagged `dev-tools`). It provides:

- **shellcheck 0.11.0** — shell script static analysis
- **shellspec 0.28.1** — BDD shell testing framework
- **kcov 43** — shell code coverage (Ubuntu 24.04 / glibc)
- **Prettier** — formatter for JSON, YAML, Markdown, JS
- **commitlint** — conventional commit message linter
- **Python 3 + pytest + pytest-cov** — Python test runner with coverage

Build the image once (or after `templates/ops/docker/dev-tools/Dockerfile`
changes):

```bash
make tools-build
```

All `make lint-*`, `make test-*`, and `make coverage-*` targets call
`tools-ensure` automatically, so you only need to rebuild manually when the
`Dockerfile` itself changes.

## Project structure

```
php-api-starter/
├── bin/                     # Executable scripts (entry points)
│   └── setup                # Main installer entry point
├── dev-tools/               # Linting and testing tool configs
├── lib/                     # Reusable bash functions/modules
├── templates/               # Files copied verbatim into generated projects
├── tests/
│   ├── python/              # Pytest suites for lib/ Python helpers
│   └── shell/               # Shellspec test specifications for bin/ and lib/
├── Makefile                 # Task runner (all contributor commands)
├── .shellspec               # Shellspec runner configuration
└── CONTRIBUTING.md
```

## Branching strategy

`main` is the protected default branch. Open a feature branch before making any
changes:

| Branch pattern  | Use case                               |
| --------------- | -------------------------------------- |
| `feat/<slug>`   | New features                           |
| `fix/<slug>`    | Bug fixes                              |
| `hotfix/<slug>` | Critical production fixes              |
| `chore/<slug>`  | Maintenance tasks (no production code) |
| `docs/<slug>`   | Documentation-only changes             |

Add the `hotfix` label manually when opening a PR from a `hotfix/*` branch.

## Commit messages

Conventional commits are **required**. Install the commit-msg hook locally to
catch violations before push.

**Format:** `<type>(<scope>): <subject>`

| Part        | Rules                                               |
| ----------- | --------------------------------------------------- |
| `<type>`    | One of the allowed types (see below)                |
| `<scope>`   | Optional, free-form (e.g. `setup`, `lib`)           |
| `<subject>` | Imperative mood, no trailing period, below 72 chars |

**Allowed types:** `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`,
`refactor`, `revert`, `style`, `test`

**Breaking changes:** append `!` after the type, e.g. `feat!: drop Node 16`.

The starter repo does not yet have a root `commitlint.config.cjs`; the valid
types and formatting rules are listed above.

## PR process

1. Run `make lint && make test` locally — all checks must pass before opening
   the PR.
2. Push your branch and open a PR against `main`.
3. Request review from a maintainer.
4. Address any reviewer comments before merge.

## Linting & testing commands

Run these commands locally before pushing to catch issues early.

### Shell linting

```bash
# Run shellcheck on bin/setup, lib/*, and shell scripts in templates/scripts/
make lint-shell
```

### GitHub workflow template linting

```bash
# Scan .github/workflows/*.yml for issues (unpinned actions, missing permissions, etc.)
make lint-github-workflows
```

### Formatting

```bash
# Check formatting — Prettier on *.{json,yaml,yml,md,js,cjs}
make lint-prettier

# Auto-fix formatting in place
make fix-prettier
```

### Shell tests

```bash
# Run the full shellspec test suite (tests/shell/)
make test-shell

# Run shellspec with kcov — generates an HTML report in var/coverage/shell/
make coverage-shell
```

### Python tests

```bash
# Run the pytest suite for lib/ Python helpers (tests/python/)
make test-python

# Run pytest with HTML coverage — report in var/coverage/python/
make coverage-python
```

## Running all checks at once

```bash
make lint test
```

This runs shellcheck, GitHub workflow scan, and Prettier (lint), followed by the
shellspec test suite and Python tests (test). All targets must pass before
opening a PR.
