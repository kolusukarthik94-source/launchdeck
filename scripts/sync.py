#!/usr/bin/env python3
"""Rebuild the discovery mirrors from the canonical skill and command files."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

PAIRS = [
    (
        ROOT / "skills" / "launchdeck" / "SKILL.md",
        ROOT / ".agents" / "skills" / "launchdeck" / "SKILL.md",
    ),
    (
        ROOT / "skills" / "launchdeck" / "SKILL.md",
        ROOT / ".claude" / "skills" / "launchdeck" / "SKILL.md",
    ),
    (
        ROOT / "commands" / "publish.md",
        ROOT / ".claude" / "commands" / "publish.md",
    ),
]


def main() -> int:
    check_only = "--check" in sys.argv[1:]
    drifted = False
    errors = False
    for source, mirror in PAIRS:
        if not source.is_file():
            print(f"missing source: {source.relative_to(ROOT)}")
            errors = True
            continue
        if mirror.is_file() and mirror.read_bytes() == source.read_bytes():
            continue
        drifted = True
        if check_only:
            print(f"out of sync: {mirror.relative_to(ROOT)}")
        else:
            mirror.parent.mkdir(parents=True, exist_ok=True)
            mirror.write_bytes(source.read_bytes())
            print(f"synced: {mirror.relative_to(ROOT)}")
    if errors or (check_only and drifted):
        return 1
    if not drifted:
        print("OK: mirrors match the canonical files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
