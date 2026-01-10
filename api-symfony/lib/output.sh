#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t output::help || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   output::help
#
# Description:
#   Prints the help block for the main script
#
# Arguments:
#   N/A
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stdout
#
# Globals:
#   BOLD         (read)
#   DARK_CYAN    (read)
#   GRAY         (read)
#   GREEN        (read)
#   ORANGE       (read)
#   PROJECT_ROOT (read)
#   RED          (read)
#   RESET        (read)
#   YELLOW       (read)
#
# Side Effects:
#   N/A
#
# Example:
#   output::help
#--------------------------------------------------
output::help() {
    sed -e "s/{BOLD}/${BOLD}/g" \
        -e "s/{DARK_CYAN}/${DARK_CYAN}/g" \
        -e "s/{GRAY}/${GRAY}/g" \
        -e "s/{GREEN}/${GREEN}/g" \
        -e "s/{ORANGE}/${ORANGE}/g" \
        -e "s/{RED}/${RED}/g" \
        -e "s/{RESET}/${RESET}/g" \
        -e "s/{YELLOW}/${YELLOW}/g" \
        "${PROJECT_ROOT}/bin/setup.help"
}
[[ -v TEST_FLAG ]] || readonly -f output::help

#--------------------------------------------------
# Function:
#   output::print_parse_error <message>
#
# Description:
#   Prints a CLI-style argument parsing error to stderr
#
# Arguments:
#   <message>  Error message to display
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stderr
#
# Globals:
#   GRAY  (read)
#   RED   (read)
#   RESET (read)
#
# Side Effects:
#   N/A
#
# Example:
#   output::print_parse_error '--domain requires a value'
#--------------------------------------------------
output::print_parse_error() {
    local message

    message="$1"

    printf '%berror:%b %s\n' "${RED}" "${RESET}" "${message}" >&2
    printf "%bTry 'setup --help' for more information.%b\n" "${GRAY}" "${RESET}" >&2
}
[[ -v TEST_FLAG ]] || readonly -f output::print_parse_error

# ─── Constants / globals ──────────────────────────────────────────────────────

# Mutable state for pending output — intentionally not readonly
_OUTPUT_PENDING_MESSAGE=''
_OUTPUT_SPINNER_PID=0

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi

# ─── Imports ──────────────────────────────────────────────────────────────────

# shellcheck source=colors.sh
source "${PROJECT_ROOT}/lib/colors.sh"
