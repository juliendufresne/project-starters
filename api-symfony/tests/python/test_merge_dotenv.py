import tempfile
import pytest
from merge_dotenv import parse_env, merge_env, render_env, merge_files, main

# -------------------------
# parse_entries
# -------------------------

def test_parse_entries_standalone_comments():
    from merge_dotenv import parse_entries

    lines = [
        "# comment 1",
        "# comment 2",
    ]

    entries = parse_entries(lines)

    assert len(entries) == 1
    assert entries[0].key is None
    assert "# comment 1" in entries[0].comments
    assert "# comment 2" in entries[0].comments
    assert entries[0].raw_lines == []

# -------------------------
# render_env
# -------------------------

def test_basic_merge(tmp_path):
    custom = """###> a ###
FOO=1
###< a ###
"""
    generated = """# header
###> a ###
FOO=2
###< a ###
"""
    expected = """# header

###> a ###
FOO=1
###< a ###
"""

    c = parse_env(custom)
    g = parse_env(generated)
    merged = merge_env(c, g)
    out = render_env(merged)

    assert out.strip() == expected.strip()


def test_generated_only_block_appended():
    custom = """###> a ###
FOO=1
###< a ###
"""
    generated = """###> b ###
BAR=2
###< b ###
"""

    expected = """###> a ###
FOO=1
###< a ###

###> b ###
BAR=2
###< b ###
"""

    merged = merge_env(parse_env(custom), parse_env(generated))
    out = render_env(merged)

    assert out.strip() == expected.strip()


def test_failure_on_missing_var():
    custom = """###> a ###
FOO=1
###< a ###
"""
    generated = """###> a ###
FOO=1
BAR=2
###< a ###
"""

    with pytest.raises(ValueError):
        merge_env(parse_env(custom), parse_env(generated))


def test_multiline_value():
    custom = """###> a ###
KEY="line1
line2"
###< a ###
"""
    generated = custom

    out = render_env(merge_env(parse_env(custom), parse_env(generated)))
    assert out.strip() == custom.strip()


def test_export_handling():
    custom = """###> a ###
export FOO=1
###< a ###
"""
    generated = custom

    out = render_env(merge_env(parse_env(custom), parse_env(generated)))
    assert out.strip() == custom.strip()


def test_duplicate_keys_remains():
    custom = """###> a ###
FOO=1
FOO=2
###< a ###
"""
    generated = """###> a ###
FOO=2
###< a ###
"""
    out = render_env(merge_env(parse_env(custom), parse_env(generated)))
    assert out.strip() == custom.strip()


def test_comments_preserved():
    custom = """###> a ###
# comment
FOO=1
###< a ###
"""
    generated = custom

    out = render_env(merge_env(parse_env(custom), parse_env(generated)))
    assert out.strip() == custom.strip()


def test_header_preserved():
    custom = """###> a ###
FOO=1
###< a ###
"""
    generated = """# HEADER
# more

###> a ###
FOO=1
###< a ###
"""
    expected = """# HEADER
# more

###> a ###
FOO=1
###< a ###
"""

    out = render_env(merge_env(parse_env(custom), parse_env(generated)))
    assert out.strip() == expected.strip()


def test_cli_overwrites(tmp_path):
    custom_file = tmp_path / "custom.env"
    generated_file = tmp_path / "generated.env"

    custom_file.write_text("""###> a ###
FOO=1
###< a ###
""")

    generated_file.write_text("""###> a ###
FOO=2
###< a ###
""")

    expected = """###> a ###
FOO=1
###< a ###
"""

    merge_files(str(custom_file), str(generated_file))

    out = generated_file.read_text()
    assert out.strip() == expected.strip()

def test_header_blank_lines_normalized():
    custom = """###> a ###
FOO=1
###< a ###
"""

    generated = """# header


###> a ###
FOO=1
###< a ###
"""
    expected = """# header

###> a ###
FOO=1
###< a ###
"""

    out = render_env(merge_env(parse_env(custom), parse_env(generated)))

    # Only one blank line after header
    assert out.strip() == expected.strip()

# -------------------------
# render_env
# -------------------------

def test_main_success(tmp_path):
    c = tmp_path / "c.env"
    g = tmp_path / "g.env"

    c.write_text("""###> a ###
FOO=1
###< a ###""")

    g.write_text("""###> a ###
FOO=1
###< a ###""")

    code = main(["merge_dotenv.py", str(c), str(g)])

    assert code == 0

def test_main_missing_args(capsys):

    code = main()
    captured = capsys.readouterr()

    assert code == 1
    assert "Usage" in captured.err

def test_main_usage_error(capsys):
    code = main(["merge_dotenv.py"])
    captured = capsys.readouterr()

    assert code == 1
    assert "Usage" in captured.err

def test_main_value_error(capsys):
    custom = "custom.env"
    generated = "generated.env"

    # fake files via monkeypatch-style trick (simplest: temp files)

    with tempfile.NamedTemporaryFile("w+", delete=False) as c:
        c.write("""###> a ###
FOO=1
###< a ###""")
        c_path = c.name

    with tempfile.NamedTemporaryFile("w+", delete=False) as g:
        g.write("""###> a ###
FOO=1
BAR=2
###< a ###""")
        g_path = g.name

    code = main(["merge_dotenv.py", c_path, g_path])
    captured = capsys.readouterr()

    assert code == 2
    assert "ERROR" in captured.err
