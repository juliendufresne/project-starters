
# no guards: variables have pretty common names and guarding on one is risky

BOLD=$'\033[1m'
DARK_CYAN=$'\033[38;2;0;139;139m'
GRAY=$'\033[2m'
GREEN=$'\033[38;2;0;200;0m'
ORANGE=$'\033[38;2;220;120;0m'
RED=$'\033[38;2;200;0;0m'
RESET=$'\033[0m'
YELLOW=$'\033[38;2;200;200;0m'

[[ -t 1 ]] || { BOLD=''; DARK_CYAN=''; GRAY=''; GREEN=''; ORANGE=''; RED=''; RESET=''; YELLOW=''; }

export BOLD
export DARK_CYAN
export GRAY
export GREEN
export ORANGE
export RED
export RESET
export YELLOW
