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
#   project::init::import_templates <install-dir>
#
# Description:
#   Make sure the directory is created
#
# Arguments:
#   <install-dir>  The directory where to install the project
#
# Returns:
#   0 when all tasks are done successfully
#   E_TEMPLATES_NOT_IMPORTED when we fail to import files in the directory
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_TEMPLATES_NOT_IMPORTED (read)
#   PROJECT_ROOT             (read)
#
# Side Effects:
#   Files are created in the installation directory
#   Removes var/ directory in the installation directory if present
#
# Example:
#   project::init::import_templates "~/my-new-project"
#--------------------------------------------------
project::init::import_templates() {
    local install_dir
    local output

    install_dir="$1"

    if ! output="$(cp -rf "${PROJECT_ROOT}/templates/." "${install_dir}" 2>&1)"
    then
        output::print_error "cannot import templates to '${install_dir}'" \
                                   'check permissions' \
                                   "${output}"

        return "${E_TEMPLATES_NOT_IMPORTED}"
    fi

    # remove coverage if present
    if [[ -d "${install_dir:?}/var" ]]
    then
        rm -r "${install_dir:?}/var"
    fi

    output::print_success 'template files imported'
}
[[ -v TEST_FLAG ]] || readonly -f project::init::import_templates

#--------------------------------------------------
# Function:
#   project::init::update_dot_env <install-dir> <domain>
#
# Description:
#   Update the docker/.env file in the installation directory to set the
#   DOMAIN and PROJECT_NAME values based on the chosen domain.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#   <domain>       The local development domain (e.g. app.localhost)
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes a success message to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   Modifies the docker/.env file in the installation directory
#
# Example:
#   project::init::update_dot_env "~/my-new-project" "myapp.localhost"
#--------------------------------------------------
project::init::update_dot_env() {
    local domain
    local install_dir
    local tmp_file

    install_dir="$1"
    domain="$2"
    tmp_file="$(mktemp -t setup.XXXXXXXXXX)"

    sed -e "s|^DOMAIN=.*|DOMAIN=${domain}|" \
        -e "s|^PROJECT_NAME=.*|PROJECT_NAME=${domain%.localhost}|" \
        "${install_dir}/ops/docker/.env" > "${tmp_file}"
    mv "${tmp_file}" "${install_dir}/ops/docker/.env"

    output::print_success 'ops/docker/.env file customized'
}
[[ -v TEST_FLAG ]] || readonly -f project::init::update_dot_env

#--------------------------------------------------
# Function:
#   project::init::main <install-dir> <domain>
#
# Description:
#   Orchestrate the project initialization stage: ensure the
#   installation directory exists, copy the template tree into it
#   and configure ops/docker/.env with the chosen domain so
#   subsequent steps have a Symfony-shaped tree to operate on.
#
# Arguments:
#   <install-dir>  The directory where to install the new project
#   <domain>       The local development domain (e.g. app.localhost)
#
# Returns:
#   0 when all tasks are done successfully
#   E_DIR_NOT_CREATED when the directory cannot be created
#   E_TEMPLATES_NOT_IMPORTED when template copy fails
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DIR_NOT_CREATED        (read)
#   E_TEMPLATES_NOT_IMPORTED (read)
#   PROJECT_ROOT             (read)
#
# Side Effects:
#   Creates the installation directory if it does not already exist
#   Copies the template tree into the installation directory
#   Removes var/ from the installation directory if present
#
# Example:
#   project::init::main "~/my-new-project" "app.localhost"
#--------------------------------------------------
project::init::main() {
    local domain
    local -i exit_status
    local install_dir

    output::print_stage '🔧' 'initializing project from templates'

    install_dir="$1"
    domain="$2"
    exit_status=0

    project::init::create_dir "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    project::init::import_templates "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    project::init::update_dot_env "${install_dir}" "${domain}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"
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
