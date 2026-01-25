#!/usr/bin/env awk -f

skip_blank == 1 && $0 ~ /^[[:space:]]*$/ {
    next
}

skip_blank == 1 {
    skip_blank = 0
}

skip != 1 && $0 ~ /^[[:space:]]*$/ {
    blank_lines = blank_lines $0 ORS
    next
}

$0 == "###> " block_name " ###" {
    skip = 1
    remove_blank_lines_after = (blank_lines == "")
    blank_lines = ""
    next
}

$0 == "###< " block_name " ###" {
    skip = 0
    skip_blank = remove_blank_lines_after
    remove_blank_lines_after = 0
    next
}

skip != 1 {
    if (blank_lines != "") {
        printf "%s", blank_lines
        blank_lines = ""
    }

    print
}

END {
    if (blank_lines != "") {
        printf "%s", blank_lines
    }
}
