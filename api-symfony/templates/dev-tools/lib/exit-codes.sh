#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ -z "${EXIT_CODES_LOADED:-}" ]] || return 0
readonly EXIT_CODES_LOADED=1

# ─── Constants / globals ──────────────────────────────────────────────────────

# install exit codes
E_INSTALL_DOCKER_DOWN=3

export E_INSTALL_DOCKER_DOWN
