import re
import sys
from dataclasses import dataclass
from typing import List, Optional, Tuple, Dict


BLOCK_START_RE = re.compile(r"^###> (.+) ###$")
BLOCK_END_RE = re.compile(r"^###< (.+) ###$")
VAR_RE = re.compile(r"^(?:export\s+)?([A-Za-z0-9_]+)=")


@dataclass
class Entry:
    comments: List[str]
    raw_lines: List[str]
    key: Optional[str]  # None for pure comments


@dataclass
class Block:
    name: str
    entries: List[Entry]


@dataclass
class EnvFile:
    header: List[str]
    blocks: List[Block]


# ------------------------
# Parsing
# ------------------------

def is_var_start(line: str) -> Optional[str]:
    m = VAR_RE.match(line)
    return m.group(1) if m else None


def parse_entries(lines: List[str]) -> List[Entry]:
    entries: List[Entry] = []
    buffer_comments: List[str] = []

    i = 0
    while i < len(lines):
        line = lines[i]

        key = is_var_start(line)

        if key:
            raw = [line]
            i += 1

            # multiline support: continue until next var or block marker
            while i < len(lines):
                next_line = lines[i]
                if is_var_start(next_line) or BLOCK_START_RE.match(next_line) or BLOCK_END_RE.match(next_line):
                    break
                raw.append(next_line)
                i += 1

            entries.append(Entry(buffer_comments, raw, key))
            buffer_comments = []
        else:
            buffer_comments.append(line)
            i += 1

    if buffer_comments:
        entries.append(Entry(buffer_comments, [], None))

    return entries


def parse_env(content: str) -> EnvFile:
    lines = content.splitlines()
    header: List[str] = []
    blocks: List[Block] = []

    i = 0
    in_block = False
    current_block_name = ""
    current_lines: List[str] = []

    while i < len(lines):
        line = lines[i]

        start = BLOCK_START_RE.match(line)
        end = BLOCK_END_RE.match(line)

        if start:
            in_block = True
            current_block_name = start.group(1)
            current_lines = []
        elif end:
            blocks.append(Block(current_block_name, parse_entries(current_lines)))
            in_block = False
            current_block_name = ""
        else:
            if in_block:
                current_lines.append(line)
            else:
                header.append(line)
        i += 1

    return EnvFile(header, blocks)


# ------------------------
# Merge logic
# ------------------------

def block_to_key_set(block: Block) -> set:
    return {entry.key for entry in block.entries if entry.key}

def merge_blocks(template: Block, scaffold: Optional[Block]) -> Block:
    template_keys = block_to_key_set(template)
    scaffold_keys = block_to_key_set(scaffold) if scaffold else set()

    # failure rule
    for key in scaffold_keys:
        if key not in template_keys:
            raise ValueError(f'Variable "{key}" exists in scaffold but not in template (block {template.name})')

    return template  # template wins entirely


def merge_env(template_env: EnvFile, scaffold_env: EnvFile) -> EnvFile:
    gen_blocks_map = {b.name: b for b in scaffold_env.blocks}
    used = set()

    merged_blocks: List[Block] = []

    for cb in template_env.blocks:
        gb = gen_blocks_map.get(cb.name)
        merged_blocks.append(merge_blocks(cb, gb))
        if gb:
            used.add(cb.name)

    # append scaffold-only blocks
    for gb in scaffold_env.blocks:
        if gb.name not in used:
            merged_blocks.append(gb)

    return EnvFile(header=scaffold_env.header, blocks=merged_blocks)


# ------------------------
# Rendering
# ------------------------

def render_entry(entry: Entry) -> List[str]:
    return entry.comments + entry.raw_lines


def render_block(block: Block) -> List[str]:
    lines = [f"###> {block.name} ###"]
    for entry in block.entries:
        lines.extend(render_entry(entry))
    lines.append(f"###< {block.name} ###")
    lines.append("")  # blank line
    return lines


def render_env(env: EnvFile) -> str:
    lines = []

    # Normalize header: remove trailing blank lines
    header = list(env.header)
    while header and header[-1].strip() == "":
        header.pop()

    # Re-add exactly one blank line if header is not empty
    if header:
        header.append("")

    lines.extend(header)
    for block in env.blocks:
        lines.extend(render_block(block))

    return "\n".join(lines).rstrip() + "\n"


# ------------------------
# CLI
# ------------------------

def merge_files(template_path: str, scaffold_path: str) -> None:
    with open(template_path) as f:
        template = parse_env(f.read())

    with open(scaffold_path) as f:
        scaffold = parse_env(f.read())

    merged = merge_env(template, scaffold)
    output = render_env(merged)

    with open(scaffold_path, "w") as f:
        f.write(output)

def main(argv=None):

    if argv is None:
        argv = sys.argv

    if len(argv) != 3:
        print("Usage: python3 merge_dotenv.py <template_env> <scaffold_env>", file=sys.stderr)
        return 1

    try:
        merge_files(argv[1], argv[2])
    except ValueError as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 2

    return 0


if __name__ == "__main__":
    sys.exit(main())
