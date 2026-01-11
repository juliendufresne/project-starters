#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t project::init::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   project::init::create_dir <install-dir>
#
# Description:
#   Make sure the directory is created, try to create it if not
#
# Arguments:
#   <install-dir>  The directory where to install the project
#
# Returns:
#   0 when all tasks are done successfully
#   E_DIR_NOT_CREATED when we fail to create the directory
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DIR_NOT_CREATED (read)
#
# Side Effects:
#   A directory is created if not already existing
#
# Example:
#   project::init::create_dir "~/my-new-project"
#--------------------------------------------------
project::init::create_dir() {
    local install_dir

    install_dir="$1"

    if [[ ! -d "${install_dir}" ]]
    then
        if ! mkdir -p "${install_dir}" 2>/dev/null
        then
            output::print_error "cannot create directory '${install_dir}'" \
                                       'check permissions or try a different location'

            return "${E_DIR_NOT_CREATED}"
        fi

        output::print_success 'directory created'
    else
        output::print_success 'directory present'
    fi
}
[[ -v TEST_FLAG ]] || readonly -f project::init::create_dir

#--------------------------------------------------
# Function:
#   project::init::main <install-dir>
#
# Description:
#   Orchestrate the project initialization stage. For now, ensure the
#   installation directory exists so subsequent steps have a place to
#   write into.
#
# Arguments:
#   <install-dir>  The directory where to install the new project
#
# Returns:
#   0 when all tasks are done successfully
#   E_DIR_NOT_CREATED when the directory cannot be created
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DIR_NOT_CREATED (read)
#
# Side Effects:
#   Creates the installation directory if it does not already exist
#
# Example:
#   project::init::main "~/my-new-project"
#--------------------------------------------------
project::init::main() {
    local install_dir

    output::print_stage '🔧' 'initializing project from templates'

    install_dir="$1"

    project::init::create_dir "${install_dir}"
}
[[ -v TEST_FLAG ]] || readonly -f project::init::main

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
