import argparse
import copy
import json
import sys
from typing import Dict, Any


ROOT_ORDER = [
    "name",
    "type",
    "description",
    "keywords",
    "homepage",
    "readme",
    "version",
    "time",
    "license",
    "authors",
    "support",
    "funding",
    "require",
    "require-dev",
    "conflict",
    "replace",
    "provide",
    "suggest",
    "autoload",
    "autoload-dev",
    "minimum-stability",
    "prefer-stable",
    "prefer-lowest",
    "repositories",
    "config",
    "scripts",
    "extra",
]


def deep_sort(value: Any) -> Any:
    """Recursively sort dictionaries."""
    if isinstance(value, dict):
        return {k: deep_sort(v) for k, v in sorted(value.items())}
    elif isinstance(value, list):
        return [deep_sort(v) for v in value]
    return value


def sort_inner_sections(data: Dict[str, Any]) -> Dict[str, Any]:
    data = copy.deepcopy(data)

    # Deep sections (autoload*)
    for section in ["autoload", "autoload-dev"]:
        if section in data and isinstance(data[section], dict):
            data[section] = deep_sort(data[section])

    return data


def order_root_keys(data: Dict[str, Any]) -> Dict[str, Any]:
    ordered = {}

    for key in ROOT_ORDER:
        if key in data:
            ordered[key] = data[key]

    for key in data:
        if key not in ordered:
            ordered[key] = data[key]

    return ordered


def format_composer(data: Dict[str, Any]) -> Dict[str, Any]:
    data = sort_inner_sections(data)
    data = order_root_keys(data)
    return data


def format_file(path: str) -> None:
    with open(path, "r") as f:
        data = json.load(f)

    formatted = format_composer(data)

    with open(path, "w") as f:
        json.dump(formatted, f, indent=4)
        f.write("\n")

def main(argv=None):
    parser = argparse.ArgumentParser(description="Format composer.json file")
    parser.add_argument("file")

    args = parser.parse_args(argv)

    try:
        format_file(args.file)
    except FileNotFoundError as e:
        print(f"File not found: {args.file}", file=sys.stderr)
        return 2

    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
