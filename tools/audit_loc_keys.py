"""Report duplicate, aliased and unused keys in the Godot localization tables."""

import argparse
from collections import defaultdict
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
CATALOGS = [ROOT / "data" / name for name in ("loc_data.gd", "loc_story_data.gd")]
QUOTED = r'"(?:[^"\\]|\\.)*"'
PAIR = rf'\{{\s*&"vi":\s*({QUOTED}),\s*&"en":\s*({QUOTED}),?\s*\}}'
ROW = re.compile(rf'^\t&"(\w+)":\s*({PAIR}|(?:LocData\.)?\w+),', re.MULTILINE)
SHARED = re.compile(rf"^const (\w+) := {PAIR}", re.MULTILINE)


def read_catalogs():
    keys = defaultdict(list)
    shared = {}
    sources = []
    for path in CATALOGS:
        source = path.read_text(encoding="utf-8-sig")
        before, table = source.split("const STRINGS := {", 1)
        table, _, after = table.partition("\n}")
        sources.extend([before, after])
        for match in SHARED.finditer(before):
            name, vi, en = match.groups()
            shared[name] = (json.loads(vi), json.loads(en))
        for match in ROW.finditer(table):
            key, value, vi, en = match.groups()
            if vi is None:
                value = value.removeprefix("LocData.")
                keys[key].append((value, shared[value]))
            else:
                keys[key].append((key, (json.loads(vi), json.loads(en))))
    return keys, sources


def find_orphans(keys, sources):
    sources = list(sources)
    for directory in ("autoload", "data", "scripts", "scenes", "tools"):
        for path in (ROOT / directory).rglob("*"):
            if path.suffix in (".gd", ".tscn") and path not in CATALOGS:
                sources.append(path.read_text(encoding="utf-8-sig"))
    text = "\n".join(sources).replace(r'\"', '"')
    references = set(re.findall(r'"(\w+)"', text))
    families = {
        r"CCTV_FEED_[1-4]": '"CCTV_FEED_%d"',
        r"SET_CONTROL_\w+": '"SET_CONTROL_%s"',
    }
    for family, template in families.items():
        if template in text:
            references.update(key for key in keys if re.fullmatch(family, key))
    first_c = re.findall(r'_c1\(&"(ENDING_1C_\w+)"', text)
    references.update(key + "_PARTIAL" for key in first_c)
    return sorted(set(keys) - references)


def audit():
    keys, sources = read_catalogs()
    translations = defaultdict(set)
    aliases = defaultdict(set)
    problems = []
    for key, definitions in keys.items():
        if len(definitions) != 1:
            problems.append(f"duplicate key: {key}")
        for origin, pair in definitions:
            translations[pair].add(origin)
            if origin != key:
                aliases[origin].add(key)
    for pair, origins in sorted(translations.items()):
        if len(origins) > 1:
            problems.append(f"duplicate copy: {', '.join(sorted(origins))} ({pair[1]})")
    problems.extend(f"unused key: {key}" for key in find_orphans(keys, sources))
    return len(keys), aliases, problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="exit with an error if any duplicate or unused key remains")
    args = parser.parse_args()
    count, aliases, problems = audit()
    for origin, keys in sorted(aliases.items()):
        print(f"shared copy {origin}: {', '.join(sorted(keys))}")
    for problem in problems:
        print(problem)
    print(f"{count} localization keys; {len(problems)} duplicate or unused definitions")
    return int(args.check and bool(problems))


if __name__ == "__main__":
    sys.exit(main())
