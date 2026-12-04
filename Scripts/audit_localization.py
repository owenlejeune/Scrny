#!/usr/bin/env python3
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STRINGS_PATH = os.path.join(ROOT, "Scrny", "Localizable.strings")
SWIFT_GLOB = os.path.join(ROOT, "Scrny", "**", "*.swift")


def main() -> int:
    with open(STRINGS_PATH, encoding="utf-8") as handle:
        strings_text = handle.read()

    defined_keys = set(re.findall(r'^"([^"\n]+)"\s*=', strings_text, re.M))
    swift_files = sorted(glob.glob(SWIFT_GLOB, recursive=True))
    all_code = "\n".join(open(path, encoding="utf-8").read() for path in swift_files)

    used_nsloc = set(re.findall(r'NSLocalizedString\(\s*"([^"\n]+)"', all_code))
    used_quoted = set(re.findall(r'"([^"\n]+)"', all_code))

    missing = sorted(used_nsloc - defined_keys)
    unused = sorted(defined_keys - used_quoted)

    print(f"Scanned {len(swift_files)} Swift files against {len(defined_keys)} localization keys.")
    if missing:
        print(f"ERROR: Missing localization keys ({len(missing)}): {missing}", file=sys.stderr)
    if unused:
        print(f"ERROR: Unused localization keys ({len(unused)}): {unused}", file=sys.stderr)

    if missing or unused:
        return 1

    print("Localization audit passed (0 missing, 0 unused).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
