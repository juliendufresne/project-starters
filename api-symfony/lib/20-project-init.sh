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
#   project::init::update_dockerfile <install-dir>
#
# Description:
#   Fetch the latest dunglas/frankenphp alpine tag from Docker Hub,
#   pull the image to get its digest, then replace placeholder base
#   image and version tokens in the project Dockerfile.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the Dockerfile is updated successfully
#   E_DOCKERFILE when the tag lookup, pull or inspect fails
#
# Outputs:
#   Progress messages and errors to stdout
#
# Globals:
#   E_DOCKERFILE (read)
#
# Side Effects:
#   Modifies docker/app/Dockerfile in the installation directory
#   Pulls a Docker image to the local daemon
#
# Example:
#   project::init::update_dockerfile "~/my-new-project"
#--------------------------------------------------
project::init::update_dockerfile() {
    local digest
    local docker_image
    local frankenphp_version
    local install_dir
    local output
    local php_version
    local selected_tag
    local tag_pattern
    local tmp_file

    install_dir="$1"

    output::print_pending 'finding latest FrankenPHP docker image'

    tmp_file="$(mktemp -t setup.XXXXXXXXXX)"

    if ! docker::tag::finder::main --max-pages 10 --page-size 100 dunglas/frankenphp &> "${tmp_file}"
    then
        output="$(cat "${tmp_file}")"
        output::print_error 'finding latest FrankenPHP docker image' 'unable to find latest docker tags\n%s\n' "${output}"
        rm "${tmp_file}"

        return "${E_DOCKERFILE}"
    fi

    tag_pattern='^([0-9]+\.[0-9]+\.[0-9]+)-php([0-9]+.[0-9]+.[0-9]+)-alpine$'
    selected_tag="$(sort -rV <"${tmp_file}" | grep -E "${tag_pattern}" | head -n 1)"
    rm -f "${tmp_file}"

    if [[ -z "${selected_tag}" ]]
    then
        output::print_error 'finding latest FrankenPHP docker image' \
            "image dunglas/frankenphp has no tags corresponding to the pattern '${tag_pattern}'\n"

        return "${E_DOCKERFILE}"
    fi

    docker_image="dunglas/frankenphp:${selected_tag}"
    output::print_success "latest FrankenPHP docker image: ${docker_image}"

    output::print_pending 'pulling FrankenPHP docker image'

    if ! output="$(docker pull "${docker_image}" 2>&1)"
    then
        output::print_error 'pulling FrankenPHP docker image' 'unable to pull docker image' "${output}"

        return "${E_DOCKERFILE}"
    fi

    if ! digest="$(docker inspect -f '{{ index .RepoDigests 0 }}' "${docker_image}" 2>&1)"
    then
        output::print_error 'pulling FrankenPHP docker image' \
            "\$ docker inspect -f '{{ index .RepoDigests 0 }}' ${docker_image} # fails" "${digest}"

        return "${E_DOCKERFILE}"
    fi

    [[ "${selected_tag}" =~ ${tag_pattern} ]]
    frankenphp_version="${BASH_REMATCH[1]}"
    php_version="${BASH_REMATCH[2]}"

    tmp_file="$(mktemp -t setup.XXXXXXXXXX)"
    sed -e "s|^FROM replace_me_with_digest|FROM ${digest}|g" \
        -e "s/{PHP version}/${php_version}/g" \
        -e "s/{FrankenPHP version}/${frankenphp_version}/g" \
        "${install_dir}/ops/docker/app/Dockerfile" > "${tmp_file}"
    mv "${tmp_file}" "${install_dir}/ops/docker/app/Dockerfile"

    output::print_success 'dockerfile file customized'
}
[[ -v TEST_FLAG ]] || readonly -f project::init::update_dockerfile

#--------------------------------------------------
# Function:
#   project::init::create_composer_files <install-dir>
#
# Description:
#   Create placeholder composer.json and composer.lock files so
#   the Docker image can be built before a real Symfony project
#   exists. These files are removed once the image is built.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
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
#   Creates composer.json and composer.lock in the installation
#   directory
#
# Example:
#   project::init::create_composer_files "~/my-new-project"
#--------------------------------------------------
project::init::create_composer_files() {
    local install_dir

    install_dir="$1"

    # Provide placeholder composer files so the Docker image can be built before a real
    # Symfony project exists. The vendor stage requires composer.json and composer.lock
    # to be present in the build context; they are removed once the image is built.
    printf '{}\n' | tee "${install_dir}/composer.json" > "${install_dir}/composer.lock"

    output::print_success 'dumb composer.(json|lock) created'
}
[[ -v TEST_FLAG ]] || readonly -f project::init::create_composer_files

#--------------------------------------------------
# Function:
#   project::init::init_git <install-dir>
#
# Description:
#   Initialize a git repository in the installation directory.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the git repository is initialized successfully
#   E_GIT_INIT when git init fails
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_GIT_INIT (read)
#
# Side Effects:
#   Initializes a git repository in the installation directory
#
# Example:
#   project::init::init_git "~/my-new-project"
#--------------------------------------------------
project::init::init_git() {
    local install_dir
    local output

    install_dir="$1"

    if ! output="$(git -C "${install_dir}" init 2>&1)"
    then
        output::print_error 'unable to initialize git repository' \
                                   'git init failed' \
                                   "${output}"

        return "${E_GIT_INIT}"
    fi

    output::print_success 'git repository initialized'
}
[[ -v TEST_FLAG ]] || readonly -f project::init::init_git

#--------------------------------------------------
# Function:
#   project::init::ensure_traefik_up <install-dir>
#
# Description:
#   Ensure the Traefik container is running. If it is not already
#   running, start it via docker compose.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when Traefik is running
#   E_TRAEFIK when docker is not running or Traefik fails to start
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_TRAEFIK (read)
#
# Side Effects:
#   May start the Traefik Docker container
#
# Example:
#   project::init::ensure_traefik_up "~/my-new-project"
#--------------------------------------------------
project::init::ensure_traefik_up() {
    local install_dir
    local output

    install_dir="$1"

    output::print_pending 'starting traefik container'

    if ! output="$(docker ps --filter name=^traefik$ --filter status=running -q 2>&1)"
    then
        output::print_error 'fail to start traefik container' 'check docker is running' "${output}"

        return "${E_TRAEFIK}"
    fi

    if [[ -z "${output}" ]] && ! output=$(docker compose -f "${install_dir}/ops/docker/traefik/compose.yaml" up -d 2>&1)
    then
        output::print_error 'fail to start traefik container' 'check error output for more details' "${output}"

        return "${E_TRAEFIK}"
    fi

    output::print_success 'traefik container is running'
}
[[ -v TEST_FLAG ]] || readonly -f project::init::ensure_traefik_up

#--------------------------------------------------
# Function:
#   project::init::main <install-dir> <domain>
#
# Description:
#   Orchestrate the full project initialization: create the
#   install directory, copy templates, configure .env, create
#   placeholder composer files, update the Dockerfile with the
#   latest FrankenPHP image, and initialize git.
#
# Arguments:
#   <install-dir>  The directory where to install the new project
#   <domain>       The local development domain (e.g. app.localhost)
#
# Returns:
#   0 when all tasks are done successfully
#   E_DIR_NOT_CREATED when the directory cannot be created
#   E_DOCKERFILE when the Dockerfile update fails
#   E_GIT_INIT when git initialization fails
#   E_TEMPLATES_NOT_IMPORTED when template copy fails
#   E_TRAEFIK when Traefik fails to start
#
# Outputs:
#   Writes everything to stdout
#
# Globals:
#   E_DIR_NOT_CREATED        (read)
#   E_DOCKERFILE             (read)
#   E_GIT_INIT               (read)
#   E_TEMPLATES_NOT_IMPORTED (read)
#   E_TRAEFIK                (read)
#
# Side Effects:
#   Creates and populates the installation directory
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

    project::init::update_dockerfile "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    project::init::create_composer_files "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    project::init::init_git "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    project::init::ensure_traefik_up "${install_dir}"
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

# shellcheck source=docker-tag-finder.sh
source "${PROJECT_ROOT}/lib/docker-tag-finder.sh"
# shellcheck source=exit-codes.sh
source "${PROJECT_ROOT}/lib/exit-codes.sh"
# shellcheck source=output.sh
source "${PROJECT_ROOT}/lib/output.sh"
