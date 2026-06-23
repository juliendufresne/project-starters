---
name: fix-shell-style
description: >
  Format shell scripts (lib/, bin/setup) to follow the
  project's bash style guide: double-bracket tests, structured docblocks, typed
  locals, blank-line rules, readonly functions, main-function wrapping, and
  dependency-first function ordering. Pass a file path, a directory, or nothing
  to scan all scripts.
---

## Scope

Arguments: `$ARGUMENTS`

Determine the target file(s) from the arguments:

- **Empty** — fix every shell script in the project:
  - `lib/*.sh` and
  - `bin/setup`.
- **Single file path** (e.g. `lib/output.sh` or `bin/setup`) — fix only
  that file.
- **Directory path** (e.g. `lib/` or `bin/`) — fix every shell script found
  recursively inside it.

Read each target file before editing it. Apply **only** the rules below; do not
refactor logic, rename identifiers, or add features.

---

## Rules

### 1 — True Bash: no single-bracket tests

Replace every `[ … ]` with `[[ … ]]`. Replace `.` (POSIX source) with `source`.

### 2 — File structure (in order)

1. Shebang + `set -euo pipefail`
2. Guard (sourced lib files only): `[[ "$( type -t <name of main or first function> || true )" != 'function' ]] || return 0`
3. `# ─── Functions ───…`
4. `# ─── Main ───…` (directly-executed scripts only; **omit for sourced lib files**)
5. `# ─── Constants / globals ───…`
6. `# ─── Imports ───…` (lib files that re-source dependencies)
7. `# ─── Execute ───…` (directly-executed scripts only):
   `[[ "${BASH_SOURCE[0]}" == "$0" ]] || return 0` then the main call

### 3 — Function docblock format

Every function must have this block immediately above it:

```
#--------------------------------------------------
# Function:
#   <name> [<signature>]
#
# Description:
#   …
#
# Arguments:
#   --option <val>  What it does
#   <positional>    What it does
#   N/A             (when no arguments)
#
# Returns:
#   0 on success
#   N on specific error
#
# Outputs:
#   Writes … to stdout/stderr
#
# Globals:
#   VAR  (read|write)
#   N/A
#
# Side Effects:
#   … or N/A
#
# Example:
#   <name> args
#--------------------------------------------------
```

Signature line rules:

- Include options and positional args; wrap optional ones in `[…]`.
- If there are more than 3 `--*` options, collapse them to `[OPTIONS]`.
- The `--` end-of-options separator is **not** listed in the Arguments section.
- Every section ends with a blank comment line (`#`) **except** the last section
  (Example).

Docblock accuracy — every section must reflect the function's actual behavior:

- **Arguments**: the signature line and the Arguments table must match the
  function's actual parameters exactly (count, names, types, optionality).
- **Returns**: list every distinct exit code the function can emit, including
  those propagated from called functions via `|| return $?` or
  `return "${CONSTANT}"`.
- **Globals**: list every global variable the function reads or writes —
  directly in its own body **and** those read by called functions whose exit
  codes propagate back to this function (e.g. via `|| return $?`). Every named
  constant that appears in the Returns section must also appear here. Sort
  entries alphabetically.
- **Side Effects**: mention any file writes, Docker operations, network calls,
  or other observable effects caused directly or through called functions; use
  `N/A` only when there are truly none.

### 4 — Local variable style

Inside every function:

1. Declare **all** locals at the very top with type annotations where
   applicable:
   - `local -i` for integers
   - `local -a` for arrays
   - `local -n` for namerefs
   - plain `local` for strings
   - **No inline initialization in declarations** (exception:
     `local exit_status=$?` to capture `$?` immediately).
2. Variable declaration list must be ordered alphabetically.
3. One blank line after the last `local` declaration.
4. Then, optionally, a call to output::print_stage (for main functions only)
5. Then assignments — set each variable as close as possible to its first use
   ("only set when needed"). Exceptions: variables that hold arguments must be
   declared after the output::print_stage call.
6. One blank line before the first executable statement when assignments follow
   the declarations.
7. The variable that holds an exit/return status must be named `exit_status`.

### 5 — Blank lines before jump statements

Add one blank line before `return`, `exit`, `continue`, and `break` **unless**
the statement is the only line in its block.

### 6 — No semicolons for code blocks

`then` and `do` must be on their own line:

```bash
# ✗
if condition; then

# ✓
if condition
then
```

Avoid `;` for code-block delimiters everywhere. One-liner `&&`/`||` chains are
fine.

### 7 — Single quotes where possible

Use `'…'` instead of `"…"` for strings that contain no variable references or
escape sequences.

### 8 — readonly functions

After every function body, add:

```bash
[[ -v TEST_FLAG ]] || readonly -f <function_name>
```

### 9 — function naming

- all functions use a prefix based on their filename `<filename-without-extension>::*`
  (replace `-` with `::` in the name).

### 10 — main function wrapping

For directly executed scripts (not sourced libs):

- Wrap all top-level logic in a `<filename-without-extension>::main` function
  (replace `-` with `::` in the name).
- Internal helpers share the same prefix.
- The execute section calls `<prefix>::main "$@"`.

### 11 — Exit status codes

- `0` — success
- `1` — reserved for generic/unclassified errors (bare `return 1` is fine)
- `2` — bad arguments (maps to `E_ARGS` in lib files)
- `3+` — named error constants from `lib/exit-codes.sh`

Do **not** introduce new numeric literals for exit codes in lib files — use the
named constants.

### 12 — Output

- use `printf` for all output except multiline strings
- use `cat` for multiline strings
- use printf-style `%s` for strings
- use printf-style `%d` for integers
- use printf-style `%b` for binary data (e.g. base64, ANSI escape sequences, colors)

### 13 — Function declaration order

Every called function must be declared **above** the function that calls it.
Among functions called at the same call-site, order follows first-call sequence.

To determine the correct order, perform a post-order depth-first traversal of
the internal call graph, starting from the file's entry-point (the `::main`
function, or the first function named in the guard for sourced libs):

1. For each function called inside a function body (in the order they appear),
   recurse into it first.
2. After all callees are placed, place the current function.
3. Skip any function already placed (handles shared dependencies).

Only consider calls to functions **defined in the same file** when building the
graph; calls to external helpers (e.g. `output::print_error`) are ignored.

**Example** — `example` calls `first_call` then `second_call`; `second_call`
calls `first_inner_call` then `second_inner_call`:

```bash
first_call()        { :; }
first_inner_call()  { :; }
second_inner_call() { :; }
second_call()       { first_inner_call; second_inner_call; }
example()           { first_call; second_call; }
```

Each function (with its docblock and `readonly -f` line) moves as a unit; do
not reorder lines within a function.

---

## Workflow

1. Determine the target file list from the arguments.
2. For each file: read it, identify all violations of the rules above, then
   apply fixes with the Edit tool (or Write for full rewrites).
3. After all edits, run shellcheck via Docker to confirm no new warnings:
   ```
   make lint-shell
   ```
4. Report a summary of what was changed per file.
