#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t docker::dev_tools::image_name || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   docker::dev_tools::image_name
#
# Description:
#   Resolve the dev-tools image name. Precedence (highest first):
#     1. DEV_IMAGE= line in <project>/templates/ops/docker/.env.local
#     2. DEV_IMAGE= line in <project>/templates/ops/docker/.env
#     3. DEV_IMAGE environment variable inherited from the caller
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
#   PROJECT_ROOT (read)
#
# Side Effects:
#   N/A
#
# Example:
#   image="$(docker::dev_tools::image_name)"
#--------------------------------------------------
docker::dev_tools::image_name() {
    local image

    image="$(
        set -a
        set +u
        # shellcheck source=/dev/null
        [[ ! -f "${PROJECT_ROOT}/templates/ops/docker/.env" ]] \
            || source "${PROJECT_ROOT}/templates/ops/docker/.env"
        # shellcheck source=/dev/null
        [[ ! -f "${PROJECT_ROOT}/templates/ops/docker/.env.local" ]] \
            || source "${PROJECT_ROOT}/templates/ops/docker/.env.local"
        set -u
        set +a

        printf '%s' "${DEV_IMAGE:-dev-tools}"
    )"

    printf '%s' "${image}"
}
[[ -v TEST_FLAG ]] || readonly -f docker::dev_tools::image_name

# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi
