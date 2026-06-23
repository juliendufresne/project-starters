import json
import pytest
from format_composer_keys import (
    sort_inner_sections,
    order_root_keys,
    format_composer,
    format_file,
    main,
)

# -------------------------
# sort_inner_sections
# -------------------------

def test_autoload_is_sorted_deeply():
    data = {
        "autoload": {
            "psr-4": {
                "Z\\": "src/Z/",
                "A\\": "src/A/",
            },
            "classmap": ["b.php", "a.php"],
        }
    }

    result = format_composer(data)

    assert list(result["autoload"]["psr-4"].keys()) == ["A\\", "Z\\"]

def test_no_mutation_deep():
    data = {
        "autoload": {
            "psr-4": {"B\\": "b/", "A\\": "a/"}
        }
    }

    import copy
    original = copy.deepcopy(data)

    result = format_composer(data)

    assert data == original
    assert result is not data
    assert result["autoload"] is not data["autoload"]


def test_sort_inner_sections_ignores_missing_sections():
    data = {"name": "app/test"}
    result = sort_inner_sections(data)
    assert result == data

# -------------------------
# order_root_keys
# -------------------------

def test_order_root_keys_basic():
    data = {
        "scripts": {},
        "name": "app/test",
        "require": {},
    }

    result = order_root_keys(data)

    assert list(result.keys())[:3] == ["name", "require", "scripts"]


def test_order_root_keys_preserves_unknown_at_end():
    data = {
        "name": "app/test",
        "custom": "value",
        "scripts": {},
    }

    result = order_root_keys(data)
    keys = list(result.keys())

    assert keys[-1] == "custom"


def test_order_root_keys_empty():
    assert order_root_keys({}) == {}


# -------------------------
# format_composer
# -------------------------

def test_format_composer_combines_behaviors():
    data = {
        "autoload": {
            "psr-4": {
                "Z\\": "src/Z/",
                "A\\": "src/A/",
            },
            "classmap": ["b.php", "a.php"],
        },
        "name": "app/test",
    }

    result = format_composer(data)

    assert list(result.keys())[0] == "name"
    assert list(result["autoload"]["psr-4"].keys()) == ["A\\", "Z\\"]


def test_format_composer_idempotent():
    data = {
        "autoload": {
            "psr-4": {
                "Z\\": "src/Z/",
                "A\\": "src/A/",
            },
            "classmap": ["b.php", "a.php"],
        },
        "name": "app/test",
    }

    once = format_composer(data)
    twice = format_composer(once)

    assert once == twice


# -------------------------
# format_file
# -------------------------

def test_format_file_writes_sorted_output(tmp_path):
    file_path = tmp_path / "composer.json"

    data = {
        "autoload": {
            "psr-4": {
                "Z\\": "src/Z/",
                "A\\": "src/A/",
            },
            "classmap": ["b.php", "a.php"],
        },
        "name": "app/test",
    }

    with open(file_path, "w") as f:
        json.dump(data, f)

    format_file(str(file_path))

    with open(file_path) as f:
        result = json.load(f)

    assert list(result.keys())[0] == "name"
    assert list(result.keys())[1] == "autoload"
    assert list(result["autoload"].keys()) == ["classmap", "psr-4"]
    assert list(result["autoload"]["psr-4"].keys()) == ["A\\", "Z\\"]


def test_format_file_invalid_json(tmp_path):
    file_path = tmp_path / "composer.json"

    file_path.write_text("invalid json")

    with pytest.raises(json.JSONDecodeError):
        format_file(str(file_path))


# -------------------------
# CLI (main)
# -------------------------

def test_main_success(tmp_path):
    file_path = tmp_path / "composer.json"

    data = {
        "autoload": {
            "psr-4": {
                "Z\\": "src/Z/",
                "A\\": "src/A/",
            },
            "classmap": ["b.php", "a.php"],
        },
        "name": "app/test",
    }

    with open(file_path, "w") as f:
        json.dump(data, f)

    main([str(file_path)])

    with open(file_path) as f:
        result = json.load(f)

    assert list(result.keys()) == ["name", "autoload"]
    assert list(result["autoload"]["psr-4"].keys()) == ["A\\", "Z\\"]


def test_main_missing_argument():
    with pytest.raises(SystemExit):
        main([])


def test_main_file_not_found(tmp_path):
    fake_file = tmp_path / "missing.json"

    result = main([str(fake_file)])

    assert result == 2
