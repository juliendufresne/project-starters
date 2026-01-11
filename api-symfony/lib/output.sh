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
#   output::print_error <stage> <hint> [<output>]
#
# Description:
#   Prints an error line for the main script
#
# Arguments:
#   <stage>   Stage where the error occurred
#   <hint>    A hint message on how to solve the issue
#   <output>  (optional) Command output to display below the hint
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stdout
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
#   output::print_error 'Argument parsing' '--domain requires a value'
#--------------------------------------------------
output::print_error() {
    local hint
    local output
    local stage

    hint="$2"
    output="${3:-}"
    stage="$1"

    printf '  %b✗ %s%b\n' "${RED}" "${stage}" "${RESET}"
    printf '    %b%s%b\n' "${GRAY}" "${hint}" "${RESET}"
    if [[ -n "${output}" ]]
    then
        printf '\n%s\n' "${output}"
    fi
}
[[ -v TEST_FLAG ]] || readonly -f output::print_error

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

#--------------------------------------------------
# Function:
#   output::print_stage <icon> <title>
#
# Description:
#   Prints a message to tell the user at what stage we are
#
# Arguments:
#   <icon>   An icon/emoji representing the stage
#   <title>  The title of the stage
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   N/A
#
# Example:
#   output::print_stage '🔧' 'Project initialization'
#--------------------------------------------------
output::print_stage() {
    printf '\n%s %s...\n\n' "$1" "$2"
}
[[ -v TEST_FLAG ]] || readonly -f output::print_stage

#--------------------------------------------------
# Function:
#   output::print_success <message>
#
# Description:
#   Prints a message when a step succeeds
#
# Arguments:
#   <message>  The message to display
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stdout
#
# Globals:
#   GREEN (read)
#   RESET (read)
#
# Side Effects:
#   N/A
#
# Example:
#   output::print_success 'Found config file'
#--------------------------------------------------
output::print_success() {
    printf '  %b✓%b %s\n' "${GREEN}" "${RESET}" "$1"
}
[[ -v TEST_FLAG ]] || readonly -f output::print_success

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
