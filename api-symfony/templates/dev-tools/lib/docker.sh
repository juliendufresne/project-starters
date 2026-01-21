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

#--------------------------------------------------
# Function:
#   docker::app::build
#
# Description:
#   Build the project Docker image using docker compose. Loads env files
#   from ops/docker/.env and ops/docker/.env.local.
#
# Arguments:
#   N/A
#
# Returns:
#   0 on success
#   non-zero when the build fails
#
# Outputs:
#   Build output goes to stdout/stderr as usual.
#
# Globals:
#   PROJECT_ROOT (read, optional — defaults to the parent of the scripts
#                directory when not set by the caller)
#
# Side Effects:
#   Builds the Docker image for the project
#
# Example:
#   docker::app::build
#--------------------------------------------------
docker::app::build() {
    local -a compose_args
    local env_file
    local -i exit_status

    pushd "${PROJECT_ROOT}" &>/dev/null
    compose_args=()
    for env_file in .env .env.local
    do
        if [[ -f "ops/docker/${env_file}" ]]
        then
            compose_args+=(--env-file "ops/docker/${env_file}")
        fi
    done

    compose_args+=(-f 'ops/docker/compose.yaml')
    exit_status=0
    DOCKER_BUILDKIT=1 COMPOSE_DOCKER_CLI_BUILD=1 docker compose "${compose_args[@]}" build || exit_status=$?
    popd &>/dev/null

    return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::app::build

# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi
