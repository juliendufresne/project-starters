#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t docker::tag::finder::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   docker::tag::finder::help [max_pages_default page_size_default]
#
# Description:
#   Prints the help block for find-docker-tag
#
# Arguments:
#   max_pages_default  Default value for --max-pages
#   page_size_default  Default value for --page-size
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stdout
#
# Globals:
#   BOLD      (read)
#   DARK_CYAN (read)
#   GRAY      (read)
#   GREEN     (read)
#   ORANGE    (read)
#   RED       (read)
#   RESET     (read)
#   YELLOW    (read)
#
# Side Effects:
#   N/A
#
# Example:
#   docker::tag::finder::help 10 100
#--------------------------------------------------
docker::tag::finder::help() {
    local max_pages_default
    local page_size_default

    max_pages_default="${1}"
    page_size_default="${2}"

    sed -e "s/{BOLD}/${BOLD}/g" \
        -e "s/{DARK_CYAN}/${DARK_CYAN}/g" \
        -e "s/{GRAY}/${GRAY}/g" \
        -e "s/{GREEN}/${GREEN}/g" \
        -e "s/{ORANGE}/${ORANGE}/g" \
        -e "s/{RED}/${RED}/g" \
        -e "s/{RESET}/${RESET}/g" \
        -e "s/{YELLOW}/${YELLOW}/g" \
        -e "s/{max_pages_default}/${max_pages_default}/g" \
        -e "s/{page_size_default}/${page_size_default}/g" \
        "${PROJECT_ROOT}/bin/find-docker-tag.help"
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::help

#--------------------------------------------------
# Function:
#   docker::tag::finder::cache_folder <repository> <page_size>
#
# Description:
#   Compute the path to a per-repository, per-page-size, per-day
#   cache folder and create it if it does not already exist.
#
# Arguments:
#   repository  Docker repository name (e.g. dunglas/frankenphp)
#   page_size   Number of tags per page (used to partition cache entries)
#
# Returns:
#   0 on success
#   E_DOCKER_TAG_CACHE_FOLDER when the cache folder cannot be created
#
# Outputs:
#   Prints the cache folder path to stdout
#
# Globals:
#   E_DOCKER_TAG_CACHE_FOLDER  (read)
#
# Side Effects:
#   Creates the cache directory if it does not exist
#
# Example:
#   docker::tag::finder::cache_folder 'dunglas/frankenphp' 100
#--------------------------------------------------
docker::tag::finder::cache_folder() {
    local cache_folder
    local output
    local page_size
    local repository
    local tmp_folder

    repository="${1}"
    page_size="${2}"

    cache_folder="$(mktemp -t docker-tag-finder.XXXXXXXXXX)"
    tmp_folder="$(dirname "${cache_folder}")"
    rm "${cache_folder}"
    cache_folder="${tmp_folder}/get-docker-tags/${repository/\//--}-${page_size-per-page}-$(date +%Y-%m-%d)"

    if [[ ! -d "${cache_folder}" ]] && ! output="$(mkdir -p "${cache_folder}" 2>&1)"
    then
        printf "could not create cache folder '%s': check the output below\n\n%s" "${cache_folder}" "${output}" >&2

        return "${E_DOCKER_TAG_CACHE_FOLDER}"
    fi

    printf '%s\n' "${cache_folder}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::cache_folder

#--------------------------------------------------
# Function:
#   docker::tag::finder::get_api_file <cache_folder> <page>
#
# Description:
#   Compute the path to the cached JSON API response file for a
#   given page number inside the cache folder.
#
# Arguments:
#   cache_folder  Cache folder path
#   page          Page number
#
# Returns:
#   0 Always
#
# Outputs:
#   Prints the API response file path to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   docker::tag::finder::get_api_file '/tmp/get-docker-tags/dunglas--frankenphp/100-per-page/2024-01-01' 1
#--------------------------------------------------
docker::tag::finder::get_api_file() {
    local cache_folder
    local page

    cache_folder="${1}"
    page="${2}"

    printf '%s/page-%d.json\n' "${cache_folder}" "${page}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::get_api_file

#--------------------------------------------------
# Function:
#   docker::tag::finder::retrieve_pages <repository> <max_pages> <page_size> <cache_folder>
#
# Description:
#   Fetch tag listing pages from the Docker Hub API and store each
#   page as a JSON file in the cache folder. Stops early if a page
#   returns a non-200 status or no more pages are available.
#
# Arguments:
#   repository    Docker repository name (e.g. dunglas/frankenphp)
#   max_pages     Maximum number of pages to fetch
#   page_size     Number of tags per page
#   cache_folder  Cache folder path where JSON files are written
#
# Returns:
#   0 on success or when fewer pages exist than max_pages
#   E_DOCKER_TAG_REPOSITORY_NOT_FOUND when the first page request fails
#
# Outputs:
#   Writes an error message to stderr when page 1 fails
#
# Globals:
#   E_DOCKER_TAG_REPOSITORY_NOT_FOUND  (read)
#
# Side Effects:
#   Creates JSON response files in the cache folder
#   Makes network requests to the Docker Hub API
#
# Example:
#   docker::tag::finder::retrieve_pages 'dunglas/frankenphp' 10 100 '/tmp/get-docker-tags/...'
#--------------------------------------------------
docker::tag::finder::retrieve_pages() {
    local cache_folder
    local -i error_page
    local -i max_pages
    local output_file
    local -i page
    local page_size
    local repository
    local response_code
    local url
    local url_template

    repository="${1}"
    max_pages="${2}"
    page_size="${3}"
    cache_folder="${4}"
    error_page=0
    url_template="https://hub.docker.com/v2/repositories/${repository}/tags/?page_size=${page_size}&page=|page|"

    for ((page=1; page<=max_pages; page++))
    do
        output_file="$(docker::tag::finder::get_api_file "${cache_folder}" "${page}")"

        if [[ "${error_page}" -ne 0 ]]
        then
            # a previous fetch succeeded
            if [[ -f "${output_file}" ]]
            then
                rm -f "${output_file}"
            fi

            continue
        fi
        # prevent from api call to avoid risking being rate-limited
        if [[ -f "${output_file}" ]]
        then
            continue
        fi

        url="${url_template/|page|/${page}}"

        response_code="$(curl -s -o "${output_file}" -w '%{response_code}' "${url}")"
        if [[ "${response_code}" != '200' ]]
        then
            error_page="${page}"
            if [[ -f "${output_file}" ]]
            then
                rm "${output_file}"
            fi
        fi
    done

    if [[ "${error_page}" -eq 1 ]]
    then
        printf 'Unable to find the repository in the docker hub' >&2

        return "${E_DOCKER_TAG_REPOSITORY_NOT_FOUND}"
    fi
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::retrieve_pages

#--------------------------------------------------
# Function:
#   docker::tag::finder::get_tag_file <cache_folder> <repository>
#
# Description:
#   Compute the path to the tags output file for a given repository
#   inside the cache folder.
#
# Arguments:
#   cache_folder  Cache folder path
#   repository    Docker repository name (e.g. dunglas/frankenphp)
#
# Returns:
#   0 Always
#
# Outputs:
#   Prints the tag file path to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   docker::tag::finder::get_tag_file /tmp/get-docker-tags/dunglas--frankenphp/100-per-page/2024-01-01 dunglas/frankenphp
#--------------------------------------------------
docker::tag::finder::get_tag_file() {
    local cache_folder
    local repository

    cache_folder="${1}"
    repository="${2}"

    printf '%s/%s.json\n' "${cache_folder}" "${repository/\//--}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::get_tag_file

#--------------------------------------------------
# Function:
#   docker::tag::finder::extract_all_tags <repository> <max_pages> <page_size> <cache_folder>
#
# Description:
#   Read all cached API response JSON files and extract tag names
#   from them, writing the full list to a single tags file. Prints
#   all tag names to stdout.
#
# Arguments:
#   repository    Docker repository name (e.g. dunglas/frankenphp)
#   max_pages     Maximum number of pages to iterate over
#   page_size     Number of tags per page (used to locate the tag file)
#   cache_folder  Cache folder path
#
# Returns:
#   0 Always
#
# Outputs:
#   Prints all extracted tag names to stdout (one per line)
#
# Globals:
#   N/A
#
# Side Effects:
#   Creates or overwrites the tags file in the cache folder
#
# Example:
#   docker::tag::finder::extract_all_tags 'dunglas/frankenphp' 10 100 '/tmp/get-docker-tags/...'
#--------------------------------------------------
docker::tag::finder::extract_all_tags() {
    local api_file
    local cache_folder
    local max_pages
    local -i page
    local page_size
    local repository
    local tag_file

    repository="${1}"
    max_pages="${2}"
    page_size="${3}"
    cache_folder="${4}"

    tag_file="$(docker::tag::finder::get_tag_file "${cache_folder}" "${repository}")"

    if [[ -f "${tag_file}" ]]
    then
        rm -f "${tag_file}"
    fi

    touch "${tag_file}"

    for ((page=1; page<=max_pages; page++))
    do
        api_file="$(docker::tag::finder::get_api_file "${cache_folder}" "${page}")"

        # case there's few pages than expected
        if [[ ! -f "${api_file}" ]]
        then
            break
        fi

        jq -r '.results[].name' "${api_file}" >> "${tag_file}"
    done

    cat "${tag_file}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::extract_all_tags

#--------------------------------------------------
# Function:
#   docker::tag::finder::main [OPTIONS] <repository>
#
# Description:
#   Parse command-line options and arguments, fetch Docker Hub tag
#   pages for the requested repository, and print all tag names to
#   stdout (one per line).
#
# Arguments:
#   --help, -h     Print usage and exit
#   --max-pages N  Maximum number of pages to fetch (default: 10, max: 100)
#   --page-size N  Number of tags per page (default: 100)
#   repository     Docker repository name (e.g. busybox, dunglas/frankenphp)
#
# Returns:
#   0 on success
#   E_ARGS on invalid arguments
#   E_DOCKER_TAG_CACHE_FOLDER when the cache folder cannot be created
#   E_DOCKER_TAG_REPOSITORY_NOT_FOUND when the repository is not found
#   E_SUCCESS when --help is requested
#
# Outputs:
#   Prints all tag names to stdout (one per line)
#   Prints error messages to stderr on invalid input
#   Prints help text to stdout when --help or -h is passed
#
# Globals:
#   E_ARGS                             (read)
#   E_DOCKER_TAG_CACHE_FOLDER          (read)
#   E_DOCKER_TAG_REPOSITORY_NOT_FOUND  (read)
#   E_SUCCESS                          (read)
#
# Side Effects:
#   Creates JSON cache files and a temporary directory
#
# Example:
#   docker::tag::finder::main busybox
#   docker::tag::finder::main --max-pages 10 --page-size 100 alpine
#--------------------------------------------------
docker::tag::finder::main() {
    local cache_folder
    local docker_repository
    local -i max_pages
    local -i max_pages_default
    local -i page_size
    local -i page_size_default
    local -a positional_arguments

    docker_repository=''
    max_pages_default=10
    page_size_default=100
    max_pages="${max_pages_default}"
    page_size="${page_size_default}"
    positional_arguments=()

    while [[ $# -gt 0 ]]
    do
        case "$1" in
            --help|-h)
                docker::tag::finder::help "${max_pages_default}" "${page_size_default}"

                return "${E_SUCCESS}"
                ;;
            --max-pages)
                if [[ $# -lt 2 ]]
                then
                    printf '  --max-pages requires a value (e.g. --max-pages 10)' >&2

                    return "${E_ARGS}"
                fi
                if [[ ! "$2" =~ ^[0-9]+$ || "$2" -eq 0 ]]
                then
                    printf '  --max-pages must be a positive number (e.g. --max-pages 10)' >&2

                    return "${E_ARGS}"
                fi
                if [[ "$2" -gt 100 ]]
                then
                    printf '  --max-pages must be a number between 1 and 100 (e.g. --max-pages 10)' >&2

                    return "${E_ARGS}"
                fi
                max_pages="$2"
                shift 2
                ;;
            --page-size)
                if [[ $# -lt 2 ]]
                then
                    printf '  --page-size requires a value (e.g. --page-size 10)' >&2

                    return "${E_ARGS}"
                fi
                if [[ ! "$2" =~ ^[0-9]+$ || "$2" -lt 1 ]]
                then
                    printf '  --page-size must be a positive number (e.g. --page-size 10)' >&2

                    return "${E_ARGS}"
                fi
                page_size="$2"
                shift 2
                ;;
            -*)
                printf "Unknown option '%s': run \`%s --help\` for usage." "$1" "$0" >&2

                return "${E_ARGS}"
                ;;
            *)
                positional_arguments+=("$1")
                shift
                ;;
        esac
    done

    docker_repository="${positional_arguments[0]:-}"

    if [[ -z "${docker_repository}" ]]
    then
        printf "Repository is required (e.g. \`%s busybox\`)" "$0"

        return "${E_ARGS}"
    fi

    if [[ "${#positional_arguments[@]}" -gt 1 ]]
    then
        printf "Unexpected argument '%s': only <repository> is accepted as a positional argument" "${positional_arguments[1]}" >&2

        return "${E_ARGS}"
    fi

    if [[ ! "${docker_repository}" =~ ^([a-z0-9]+/)?[a-z0-9]+([._-][a-z0-9]+)*$ ]]
    then
        printf "<repository> '%s' is not a valid repository name\n" "${docker_repository}" >&2

        return "${E_ARGS}"
    fi

    if [[ -z "${BASH_REMATCH[1]:-}" ]]
    then
        docker_repository="library/${docker_repository}"
    fi

    cache_folder="$(docker::tag::finder::cache_folder "${docker_repository}" "${page_size}")" || return $?

    docker::tag::finder::retrieve_pages "${docker_repository}" "${max_pages}" "${page_size}" "${cache_folder}" || return $?

    docker::tag::finder::extract_all_tags "${docker_repository}" "${max_pages}" "${page_size}" "${cache_folder}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::tag::finder::main

# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi

# ─── Imports ──────────────────────────────────────────────────────────────────

# shellcheck source=colors.sh
source "${PROJECT_ROOT}/lib/colors.sh"
# shellcheck source=exit-codes.sh
source "${PROJECT_ROOT}/lib/exit-codes.sh"
