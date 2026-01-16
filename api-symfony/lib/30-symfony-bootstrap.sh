#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t symfony::bootstrap::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   symfony::bootstrap::docker_compose_run <install-dir> [OPTIONS]
#
# Description:
#   Run a command inside the app Docker container using docker
#   compose run. Must be called from the installation directory.
#   Automatically includes .env and .env.local when present.
#
# Arguments:
#   <install-dir> location of the installation
#   See docker compose run for arguments list
#
# Returns:
#   0 when the command succeeds
#   1 when not invoked from the installation directory
#
# Outputs:
#   Writes error messages to stdout
#   Passes through the container command output
#
# Globals:
#   N/A
#
# Side Effects:
#   Runs an ephemeral Docker container (removed after execution)
#
# Example:
#   symfony::bootstrap::docker_compose_run ~/my-new-project composer install
#--------------------------------------------------
symfony::bootstrap::docker_compose_run() {
    local -a compose_args
    local env_file
    local -i exit_status
    local group_id
    local install_dir
    local user_id

    install_dir="${1}"
    shift
    pushd "${install_dir}" >/dev/null

    compose_args=()
    for env_file in .env .env.local
    do
        if [[ -f "ops/docker/${env_file}" ]]
        then
            compose_args+=(--env-file "ops/docker/${env_file}")
        fi
    done

    # make sure we're in install folder
    if [[ ! -f ops/docker/compose.yaml ]]
    then
        printf 'missing file ops/docker/compose.yaml\n' >&2

        popd >/dev/null

        return 1
    fi

    compose_args+=(-f ops/docker/compose.yaml)

    user_id="$(id -u)"
    group_id="$(id -g)"
    exit_status=0
    HOST_UID="${user_id}" HOST_GID="${group_id}" docker compose "${compose_args[@]}" run --no-deps --rm -T app "$@" || exit_status=$?

    popd >/dev/null

    return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::docker_compose_run

#--------------------------------------------------
# Function:
#   symfony::bootstrap::create_project <install-dir>
#
# Description:
#   Create a new Symfony skeleton project inside a scaffold/
#   subdirectory of the installation directory using Composer
#   inside the Docker container.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the Symfony skeleton is created successfully
#   E_COMPOSER_SKELETON when composer create-project fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_COMPOSER_SKELETON (read)
#
# Side Effects:
#   Creates a scaffold/ directory with a Symfony skeleton inside
#   the installation directory
#
# Example:
#   symfony::bootstrap::create_project ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::create_project() {
    local -a command_args
    local install_dir
    local output

    output::print_pending 'creating symfony skeleton'

    install_dir="$1"
    command_args=()
    command_args+=(composer create-project symfony/skeleton scaffold)
    command_args+=(--prefer-dist --no-interaction)

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'symfony skeleton installation' \
            'composer create-project failed' \
            "${output}"

        return "${E_COMPOSER_SKELETON}"
    fi

    output::print_success 'symfony skeleton installed'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::create_project

#--------------------------------------------------
# Function:
#   symfony::bootstrap::main <install-dir>
#
# Description:
#   Orchestrate the Symfony bootstrap phase by installing the
#   Symfony skeleton inside the installation directory.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the bootstrap completes successfully
#   E_COMPOSER_SKELETON when the Symfony skeleton install fails
#
# Outputs:
#   Writes progress and success messages to stdout
#
# Globals:
#   E_COMPOSER_SKELETON (read)
#
# Side Effects:
#   Creates scaffold/ with a Symfony skeleton inside the
#   installation directory
#
# Example:
#   symfony::bootstrap::main ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::main() {
    local -i exit_status
    local install_dir

    output::print_stage '📦' 'Installing Symfony and dependencies'

    install_dir="$1"

    symfony::bootstrap::create_project "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::main


# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi

# ─── Imports ──────────────────────────────────────────────────────────────────

# shellcheck source=exit-codes.sh
source "${PROJECT_ROOT}/lib/exit-codes.sh"
# shellcheck source=output.sh
source "${PROJECT_ROOT}/lib/output.sh"
