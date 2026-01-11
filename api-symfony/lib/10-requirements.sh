#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t requirements::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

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
#   requirements::main
#
# Description:
#   Main script of this lib. Ensure the host has every requirements to proceed
#   with the installation setup.
#
# Arguments:
#   N/A
#
# Returns:
#   0 when all requirements are met
#   E_SOFTWARE_REQUIREMENTS when one software is not installed
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_SOFTWARE_REQUIREMENTS (read)
#
# Side Effects:
#   N/A
#
# Example:
#   requirements::main
#--------------------------------------------------
requirements::main() {
    local -i exit_status

    output::print_stage '🔍' 'Checking prerequisites'

    exit_status=0

    requirements::docker_is_installed || exit_status=$?

    if [[ "${exit_status}" -ne 0 ]]
    then
        return "${E_SOFTWARE_REQUIREMENTS}"
    fi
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

# shellcheck source=exit-codes.sh
source "${PROJECT_ROOT}/lib/exit-codes.sh"
# shellcheck source=output.sh
source "${PROJECT_ROOT}/lib/output.sh"
