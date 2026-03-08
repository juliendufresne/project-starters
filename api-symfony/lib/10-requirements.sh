#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t requirements::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   requirements::jq
#
# Description:
#   Ensure jq tool is installed on the host
#
# Arguments:
#   N/A
#
# Returns:
#   0 when requirement is met
#   1 when jq is not installed
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::jq
#--------------------------------------------------
requirements::jq() {
    if ! command -v jq &>/dev/null
    then
        output::print_error 'jq is not installed or not accessible' 'install jq: https://jqlang.org/download/'

        return 1
    fi

    output::print_success 'jq is installed and accessible'
}
[[ -v TEST_FLAG ]] || readonly -f requirements::jq

#--------------------------------------------------
# Function:
#   requirements::mkcert [<show-success>]
#
# Description:
#   Ensure mkcert tool is installed on the host
#
# Arguments:
#   <show-success>  When 0 (default), display success message; when non-zero, skip it
#
# Returns:
#   0 when requirement is met
#   1 when mkcert is not installed
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::mkcert
#   requirements::mkcert 1 # to skip success message
#--------------------------------------------------
requirements::mkcert() {
    local show_success

    show_success="${1:-0}"

    if ! command -v mkcert &>/dev/null
    then
        output::print_error 'mkcert is not installed or not accessible' 'install mkcert: https://github.com/FiloSottile/mkcert#installation'

        return 1
    fi

    if [[ "${show_success}" -eq 0 ]]
    then
        output::print_success 'mkcert is installed and accessible'
    fi
}
[[ -v TEST_FLAG ]] || readonly -f requirements::mkcert

#--------------------------------------------------
# Function:
#   requirements::docker_is_installed [<show-success>]
#
# Description:
#   Ensure docker is installed on the host
#
# Arguments:
#   <show-success>  When 0 (default), display success message; when non-zero, skip it
#
# Returns:
#   0 when requirement is met
#   1 when docker is not installed
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::docker_is_installed
#   requirements::docker_is_installed 1 # to skip success message
#--------------------------------------------------
requirements::docker_is_installed() {
    local show_success

    show_success="${1:-0}"

    if ! command -v docker &>/dev/null
    then
        output::print_error 'docker is not installed or not accessible' 'install Docker: https://docs.docker.com/get-docker'

        return 1
    fi

    if [[ "${show_success}" -eq 0 ]]
    then
        output::print_success 'docker is installed and accessible'
    fi
}
[[ -v TEST_FLAG ]] || readonly -f requirements::docker_is_installed

#--------------------------------------------------
# Function:
#   requirements::docker_is_running
#
# Description:
#   Ensure docker is running on the host
#
# Arguments:
#   N/A
#
# Returns:
#   0 when requirement is met
#   E_DOCKER_DOWN when docker is not running
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DOCKER_DOWN (read)
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::docker_is_running
#--------------------------------------------------
requirements::docker_is_running() {
    output::print_pending 'ensuring docker daemon is running'
    if ! docker info &>/dev/null
    then
        output::print_error 'ensuring docker daemon is running' \
            'check daemon status and permissions: https://docs.docker.com/get-docker'

        return "${E_DOCKER_DOWN}"
    fi

    output::print_success 'docker daemon is running'
}
[[ -v TEST_FLAG ]] || readonly -f requirements::docker_is_running

#--------------------------------------------------
# Function:
#   requirements::domain_is_available <domain>
#
# Description:
#   Ensure the domain is not already in use by another project
#
# Arguments:
#   <domain>  The local development domain (e.g. app.localhost)
#
# Returns:
#   0 when requirement is met
#   E_DOMAIN_IN_USE when the domain is already in use
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DOMAIN_IN_USE (read)
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::domain_is_available 'app.localhost'
#--------------------------------------------------
requirements::domain_is_available() {
    local domain
    local output
    local project_name

    domain="$1"
    project_name="${domain%.localhost}"

    output="$(docker ps --filter "label=com.docker.compose.project=${project_name}" -q 2>/dev/null)"

    if [[ -n "${output}" ]]
    then
        output::print_error "docker project '${project_name}' is already running" \
            "two projects named '${project_name}' would build and run the same containers and images; stop it or use a different domain"

        return "${E_DOMAIN_IN_USE}"
    fi

    output::print_success "domain '${domain}' is available"
}
[[ -v TEST_FLAG ]] || readonly -f requirements::domain_is_available

#--------------------------------------------------
# Function:
#   requirements::dev_tools
#
# Description:
#   Ensure the dev-tools Docker image exists, building it from
#   ops/docker/dev-tools/Dockerfile if it is not already present.
#
# Arguments:
#   N/A
#
# Returns:
#   0 when the image is ready
#   E_DEV_TOOLS when the image could not be built
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_DEV_TOOLS (read)
#
# Side Effects:
#   May build the dev-tools Docker image
#
# Example:
#   requirements::dev_tools
#--------------------------------------------------
requirements::dev_tools() {
    local image
    local output
    local starter_dir

    image="$(docker::dev_tools::image_name)"
    starter_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    output::print_pending 'building dev-tools docker image'

    if ! docker image inspect "${image}" &>/dev/null && ! output=$(DOCKER_BUILDKIT=1 docker build -t "${image}" -f "${starter_dir}/templates/ops/docker/dev-tools/Dockerfile" "${starter_dir}" 2>&1)
    then
        output::print_error 'failed to build dev-tools image' \
            'check docker is running and see output below' "${output}"

        return "${E_DEV_TOOLS}"
    fi

    output::print_success 'dev-tools image is ready'
}
[[ -v TEST_FLAG ]] || readonly -f requirements::dev_tools

#--------------------------------------------------
# Function:
#   requirements::github_workflows
#
# Description:
#   Ensure templates/.github/workflows/*.yaml files are correct
#   (no invalid shell scripts, no out-of-date actions)
#
# Arguments:
#   N/A
#
# Returns:
#   0 when requirement is met
#   E_GITHUB_WORKFLOWS when workflow files contain issues
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_GITHUB_WORKFLOWS (read)
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::github_workflows
#--------------------------------------------------
requirements::github_workflows() {
    local output

    output::print_pending 'scanning GitHub workflow files'

    if ! output="$(make github-actions-outdated 2>&1)"
    then
        output::print_error 'GitHub workflow files contain issues' \
            'run make github-actions-outdated for details, make fix-github-workflows to fix GitHub actions formatting and make github-actions-update to fix out-of-date GitHub actions' \
            "${output}"

        return "${E_GITHUB_WORKFLOWS}"
    fi

    output::print_success 'GitHub workflow files are valid'
}
[[ -v TEST_FLAG ]] || readonly -f requirements::github_workflows

#--------------------------------------------------
# Function:
#   requirements::main <domain>
#
# Description:
#   Main script of this lib. Ensure the host has every requirements to proceed
#   with the installation setup.
#
# Arguments:
#   <domain>  The domain we want to use in development for the new project
#
# Returns:
#   0 when all requirements are met
#   E_SOFTWARE_REQUIREMENTS when one software is not installed
#   E_DOCKER_DOWN when docker is not available (not up)
#   E_DOMAIN_IN_USE when the specified domain is already in use
#   E_DEV_TOOLS when the dev-tools image could not be built
#   E_GITHUB_WORKFLOWS when workflow files contain issues
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DEV_TOOLS             (read)
#   E_DOCKER_DOWN           (read)
#   E_DOMAIN_IN_USE         (read)
#   E_GITHUB_WORKFLOWS      (read)
#   E_SOFTWARE_REQUIREMENTS (read)
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::main 'app.localhost'
#--------------------------------------------------
requirements::main() {
    local domain
    local -i exit_status

    output::print_stage '🔍' 'Checking prerequisites'

    domain="$1"
    exit_status=0

    requirements::jq || exit_status=$?
    requirements::mkcert "${exit_status}" || exit_status=$?
    requirements::docker_is_installed "${exit_status}" || exit_status=$?

    if [[ "${exit_status}" -ne 0 ]]
    then
        return "${E_SOFTWARE_REQUIREMENTS}"
    fi

    requirements::docker_is_running || return $?
    requirements::domain_is_available "${domain}" || return $?
    requirements::dev_tools || return $?
    requirements::github_workflows
}
[[ -v TEST_FLAG ]] || readonly -f requirements::main

# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi

# ─── Imports ──────────────────────────────────────────────────────────────────

# shellcheck source=docker.sh
source "${PROJECT_ROOT}/lib/docker.sh"
# shellcheck source=exit-codes.sh
source "${PROJECT_ROOT}/lib/exit-codes.sh"
# shellcheck source=output.sh
source "${PROJECT_ROOT}/lib/output.sh"
