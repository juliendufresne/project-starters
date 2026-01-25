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

#--------------------------------------------------
# Function:
#   docker::dev_tools::image_name
#
# Description:
#   Resolve the dev-tools image name.  Precedence (highest first):
#     1. DEV_IMAGE environment variable (already exported by the shell)
#     2. DEV_IMAGE= line in <project>/ops/docker/.env.local
#     3. DEV_IMAGE= line in <project>/ops/docker/.env
#     4. Hard-coded default: dev-tools
#
# Arguments:
#   N/A
#
# Returns:
#   0 Always
#
# Outputs:
#   Prints the image name to stdout
#
# Globals:
#   DEV_IMAGE    (read, optional)
#   PROJECT_ROOT (read, optional — defaults to the parent of the scripts
#                directory when not set by the caller)
#
# Side Effects:
#   N/A
#
# Example:
#   image="$(docker::dev_tools::image_name)"
#--------------------------------------------------
docker::dev_tools::image_name() {
    local dev_image_name

    dev_image_name="${DEV_IMAGE:-}"

    if [[ -z "${dev_image_name}" ]]
    then
        dev_image_name="$(
            set -a
            # shellcheck source=/dev/null
            [[ -f "${PROJECT_ROOT}/ops/docker/.env" ]] && source "${PROJECT_ROOT}/ops/docker/.env"
            # shellcheck source=/dev/null
            [[ -f "${PROJECT_ROOT}/ops/docker/.env.local" ]] && source "${PROJECT_ROOT}/ops/docker/.env.local"
            printf '%s' "${DEV_IMAGE:-dev-tools}"
        )"
    fi

    printf '%s' "${dev_image_name:-dev-tools}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::dev_tools::image_name

#--------------------------------------------------
# Function:
#   docker::dev_tools::build
#
# Description:
#   Build the dev-tools Docker image from ops/docker/dev-tools/Dockerfile.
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
#   Builds the dev-tools Docker image
#
# Example:
#   docker::dev_tools::build
#--------------------------------------------------
docker::dev_tools::build() {
    local dev_image_name
    local -i exit_status

    pushd "${PROJECT_ROOT}" &>/dev/null

    dev_image_name="$(docker::dev_tools::image_name)"
    exit_status=0
    DOCKER_BUILDKIT=1 docker build -t "${dev_image_name}" -f ops/docker/dev-tools/Dockerfile . || exit_status=$?

    popd &>/dev/null

    return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::dev_tools::build

#--------------------------------------------------
# Function:
#   docker::traefik::running_id
#
# Description:
#   Print the container ID of the running Traefik container, or nothing
#   when Traefik is not running.
#
# Arguments:
#   N/A
#
# Returns:
#   0 when docker ps succeeds (even if no container is running)
#   non-zero when the docker ps command itself fails
#
# Outputs:
#   Prints the container ID to stdout, or nothing when not running
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   id="$(docker::traefik::running_id)"
#--------------------------------------------------
docker::traefik::running_id() {
    docker ps --filter name=^traefik$ --filter status=running -q
}
[[ -v TEST_FLAG ]] || readonly -f docker::traefik::running_id

#--------------------------------------------------
# Function:
#   docker::traefik::start
#
# Description:
#   Start the Traefik container via docker compose.
#
# Arguments:
#   N/A
#
# Returns:
#   0 on success
#   non-zero when docker compose fails
#
# Outputs:
#   Compose output goes to stdout/stderr as usual.
#
# Globals:
#   PROJECT_ROOT (read, optional — defaults to the parent of the scripts
#                directory when not set by the caller)
#
# Side Effects:
#   Starts the Traefik Docker container
#
# Example:
#   docker::traefik::start
#--------------------------------------------------
docker::traefik::start() {
    local -i exit_status

    pushd "${PROJECT_ROOT}" &>/dev/null
    exit_status=0
    docker compose -f ops/docker/traefik/compose.yaml up -d || exit_status=$?
    popd &>/dev/null

    return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::traefik::start

# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi
