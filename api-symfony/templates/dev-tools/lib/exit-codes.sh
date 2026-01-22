#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ -z "${EXIT_CODES_LOADED:-}" ]] || return 0
readonly EXIT_CODES_LOADED=1

# ─── Constants / globals ──────────────────────────────────────────────────────

# install exit codes
E_ARGS=2
E_INSTALL_DOCKER_DOWN=3
E_INSTALL_CUSTOMIZE_DOCKER_ENV=4
E_INSTALL_DOCKER_NOT_INSTALLED=5
E_INSTALL_DOCKER_NOT_RUNNING=6
E_INSTALL_APP_IMAGE=7
E_INSTALL_DEV_TOOLS_IMAGE=8

export E_ARGS
export E_INSTALL_DOCKER_DOWN
export E_INSTALL_CUSTOMIZE_DOCKER_ENV
export E_INSTALL_DOCKER_NOT_INSTALLED
export E_INSTALL_DOCKER_NOT_RUNNING
export E_INSTALL_APP_IMAGE
export E_INSTALL_DEV_TOOLS_IMAGE
