#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t reconcile::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   reconcile::cleanup_scaffold <install-dir>
#
# Description:
#   Remove unused directories from the Symfony scaffold folder
#   that conflict with or are not needed in the starter template.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when directories are removed
#   E_RECONCILE_CLEANUP when rm is unable to remove the directories
#
# Outputs:
#   Writes a success message to stdout
#
# Globals:
#   E_RECONCILE_CLEANUP (read)
#
# Side Effects:
#   Removes scaffold/src/Controller and scaffold/var directories
#
# Example:
#   reconcile::cleanup_scaffold "~/my-new-project"
#--------------------------------------------------
reconcile::cleanup_scaffold() {
    local -a directories
    local install_dir
    local output

    install_dir="$1"
    directories=()

    directories+=("${install_dir}/scaffold/src/Controller")
    directories+=("${install_dir}/scaffold/var")

    if ! output="$(rm -r "${directories[@]}" 2>&1)"
    then
        output::print_error 'unable to cleanup scaffold directories' \
                                   'check the output below' "${output}"

        return "${E_RECONCILE_CLEANUP}"
    fi

    output::print_success 'removed unused scaffold directories'
}
[[ -v TEST_FLAG ]] || readonly -f reconcile::cleanup_scaffold

#--------------------------------------------------
# Function:
#   reconcile::main <install-dir>
#
# Description:
#   Orchestrate the reconciliation phase by removing unused
#   directories generated under the Symfony scaffold folder.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when reconciliation completes successfully
#   E_RECONCILE_CLEANUP from reconcile::cleanup_scaffold
#
# Outputs:
#   Writes progress and success messages to stdout
#
# Globals:
#   E_RECONCILE_CLEANUP (read)
#
# Side Effects:
#   Removes unused directories from scaffold/ inside the
#   installation directory
#
# Example:
#   reconcile::main "~/my-new-project"
#--------------------------------------------------
reconcile::main() {
    local -i exit_status
    local install_dir

    output::print_stage '🔧' 'Reconciling scaffold with committed versions'

    install_dir="$1"
    exit_status=0

    reconcile::cleanup_scaffold "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f reconcile::main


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
