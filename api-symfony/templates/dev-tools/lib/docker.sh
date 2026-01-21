#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t docker::is_installed || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   docker::is_installed
#
# Description:
#   Verify that the Docker binary is installed and accessible in PATH.
#
# Arguments:
#   N/A
#
# Returns:
#   0 when Docker is installed
#   1 when Docker is not installed
#
# Outputs:
#   N/A
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   docker::is_installed
#--------------------------------------------------
docker::is_installed() {
    command -v docker &> /dev/null
}
[[ -v TEST_FLAG ]] || readonly -f docker::is_installed

#--------------------------------------------------
# Function:
#   docker::is_running
#
# Description:
#   Verify that the Docker daemon is currently running.
#
# Arguments:
#   N/A
#
# Returns:
#   0 when Docker daemon is running
#   1 when Docker daemon is not running
#
# Outputs:
#   N/A
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   docker::is_running
#--------------------------------------------------
docker::is_running() {
    docker info &> /dev/null
}
[[ -v TEST_FLAG ]] || readonly -f docker::is_running
