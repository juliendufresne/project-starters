#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ -z "${E_SUCCESS:-}" ]] || return 0

# ─── Constants / globals ──────────────────────────────────────────────────────

## cross-executable exit codes

# ordered by the execution sequence
readonly E_SUCCESS=0                   # Success
readonly E_ARGS=2                      # Argument error

export E_SUCCESS
export E_ARGS

## bin/setup specific

readonly E_HELP=100                    # [internal] only used internally because exit makes shellspec fail
# 10-requirements.sh
readonly E_SOFTWARE_REQUIREMENTS=3     # One (or more) software used by this script is not installed

export E_HELP
export E_SOFTWARE_REQUIREMENTS
