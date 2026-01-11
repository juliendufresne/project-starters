#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t output::help || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   output::clear_pending::tty <message>
#
# Description:
#   TTY-specific implementation: kills the spinner process and erases
#   the pending line by overwriting it with spaces. Assumes stdout is
#   a TTY; use output::clear_pending for the guarded variant.
#
# Arguments:
#   <message>  The message that was displayed on the pending line
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes \r + spaces + \r to stdout
#
# Globals:
#   _OUTPUT_SPINNER_PID (read/write)
#
# Side Effects:
#   Kills the spinner background process when one is active
#
# Example:
#   output::clear_pending::tty 'doing something'
#--------------------------------------------------
output::clear_pending::tty() {
    local message
    local -i width

    message="$1"

    if [[ "${_OUTPUT_SPINNER_PID}" -ne 0 ]]
    then
        kill "${_OUTPUT_SPINNER_PID}" 2>/dev/null
        wait "${_OUTPUT_SPINNER_PID}" 2>/dev/null || true
        _OUTPUT_SPINNER_PID=0
    fi

    # 2 (indent) + 1 (spinner) + 1 (space) + message length
    width=$(( 4 + ${#message} ))
    printf '\r%*s\r' "${width}" ''
}
[[ -v TEST_FLAG ]] || readonly -f output::clear_pending::tty

#--------------------------------------------------
# Function:
#   output::clear_pending
#
# Description:
#   If a pending line is active, kill the spinner and erase the line
#   by overwriting it with spaces. No-op when there is no pending
#   line or when stdout is not a TTY.
#
# Arguments:
#   N/A
#
# Returns:
#   0 Always
#
# Outputs:
#   Overwrites the pending line with spaces on TTY stdout
#
# Globals:
#   _OUTPUT_PENDING_MESSAGE (read/write)
#   _OUTPUT_SPINNER_PID     (read/write)
#
# Side Effects:
#   Kills the spinner background process when one is active
#
# Example:
#   output::clear_pending
#--------------------------------------------------
output::clear_pending() {
    local message

    [[ -n "${_OUTPUT_PENDING_MESSAGE}" ]] || return 0

    message="${_OUTPUT_PENDING_MESSAGE}"
    _OUTPUT_PENDING_MESSAGE=''

    [[ ! -t 1 ]] || output::clear_pending::tty "${message}"
}
[[ -v TEST_FLAG ]] || readonly -f output::clear_pending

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
#   GRAY                    (read)
#   RED                     (read)
#   RESET                   (read)
#   _OUTPUT_PENDING_MESSAGE (read/write)
#   _OUTPUT_SPINNER_PID     (read/write)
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

    output::clear_pending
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
#   output::print_pending::tty::loop <message>
#
# Description:
#   Inner animation loop for the TTY spinner. Cycles through Braille
#   spinner frames in an infinite loop, overwriting the current line on
#   each iteration. Designed to run as a background process; callers
#   must kill it when the pending step is complete.
#
# Arguments:
#   <message>  The step description displayed next to the spinner
#
# Returns:
#   Does not return (infinite loop; terminated by signal)
#
# Outputs:
#   Writes spinner frames to stdout on TTY only
#
# Globals:
#   DARK_CYAN (read)
#   RESET     (read)
#
# Side Effects:
#   N/A
#
# Example:
#   output::print_pending::tty::loop 'doing something' &
#--------------------------------------------------
output::print_pending::tty::loop() {
    local -a frames
    local -i i
    local message

    message="$1"
    frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    i=0

    while true
    do
        [[ ! -t 1 ]] || printf '\r  %b%s%b %s' "${DARK_CYAN}" "${frames[$(( i % ${#frames[@]} ))]}" "${RESET}" "${message}"
        i=$(( i + 1 ))
        sleep 0.1
    done
}
[[ -v TEST_FLAG ]] || readonly -f output::print_pending::tty::loop

#--------------------------------------------------
# Function:
#   output::print_pending::tty <message>
#
# Description:
#   TTY-specific implementation: prints the first spinner frame and
#   starts the animation loop in the background. Assumes stdout is a
#   TTY; use output::print_pending for the guarded variant.
#
# Arguments:
#   <message>  The step description to display
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes the initial spinner frame to stdout
#
# Globals:
#   DARK_CYAN           (read)
#   RESET               (read)
#   _OUTPUT_SPINNER_PID (write)
#
# Side Effects:
#   Starts a spinner background process
#
# Example:
#   output::print_pending::tty 'doing something'
#--------------------------------------------------
output::print_pending::tty() {
    local message

    message="$1"

    printf '  %b%s%b %s' "${DARK_CYAN}" '⠋' "${RESET}" "${message}"

    ( output::print_pending::tty::loop "${message}" ) &
    _OUTPUT_SPINNER_PID=$!
}
[[ -v TEST_FLAG ]] || readonly -f output::print_pending::tty

#--------------------------------------------------
# Function:
#   output::print_pending <message>
#
# Description:
#   Prints a spinning progress indicator for a long-running step.
#   On a TTY the spinner animates in-place until cleared by the
#   next call to print_success, print_error, or clear_pending.
#   On a non-TTY a static line is printed instead.
#
# Arguments:
#   <message>  The step description to display
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes to stdout
#
# Globals:
#   DARK_CYAN               (read)
#   RESET                   (read)
#   _OUTPUT_PENDING_MESSAGE (write)
#   _OUTPUT_SPINNER_PID     (write)
#
# Side Effects:
#   Starts a spinner background process on TTY stdout
#
# Example:
#   output::print_pending 'doing something'
#--------------------------------------------------
output::print_pending() {
    local message

    message="$1"
    _OUTPUT_PENDING_MESSAGE="${message}"

    [[ -t 1 ]] || printf '  … %s\n' "${message}"
    ! [[ -t 1 ]] || output::print_pending::tty "${message}"
}
[[ -v TEST_FLAG ]] || readonly -f output::print_pending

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
#   GREEN                   (read)
#   RESET                   (read)
#   _OUTPUT_PENDING_MESSAGE (read/write)
#   _OUTPUT_SPINNER_PID     (read/write)
#
# Side Effects:
#   N/A
#
# Example:
#   output::print_success 'Found config file'
#--------------------------------------------------
output::print_success() {
    output::clear_pending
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
