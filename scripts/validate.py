#!/usr/bin/env python3
"""Validate the LaunchDeck multi-agent package."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILL = ROOT / "skills" / "launchdeck" / "SKILL.md"
SKILL_MIRRORS = [
    ROOT / ".agents" / "skills" / "launchdeck" / "SKILL.md",
    ROOT / ".claude" / "skills" / "launchdeck" / "SKILL.md",
]
COMMAND = ROOT / "commands" / "publish.md"
COMMAND_MIRRORS = [ROOT / ".claude" / "commands" / "publish.md"]
OPENCODE_COMMAND = ROOT / ".opencode" / "command" / "publish.md"
MANIFESTS = [
    ROOT / ".claude-plugin" / "plugin.json",
    ROOT / ".codex-plugin" / "plugin.json",
]
MARKETPLACE = ROOT / ".claude-plugin" / "marketplace.json"
README = ROOT / "README.md"
AGENTS = ROOT / "AGENTS.md"
CHANGELOG = ROOT / "CHANGELOG.md"
STALE_SCAN = [
    SKILL,
    *SKILL_MIRRORS,
    COMMAND,
    *COMMAND_MIRRORS,
    OPENCODE_COMMAND,
    README,
    AGENTS,
    ROOT / "CLAUDE.md",
    *MANIFESTS,
    MARKETPLACE,
]

failures: list[str] = []


def fail(message: str) -> None:
    failures.append(message)


def read(path: Path) -> str:
    if not path.is_file():
        fail(f"missing file: {path.relative_to(ROOT)}")
        return ""
    return path.read_text(encoding="utf-8")


def frontmatter(path: Path) -> dict[str, str]:
    text = read(path)
    if not text:
        return {}
    if not text.startswith("---"):
        fail(f"missing frontmatter: {path.relative_to(ROOT)}")
        return {}
    parts = text.split("---", 2)
    if len(parts) < 3:
        fail(f"unterminated frontmatter: {path.relative_to(ROOT)}")
        return {}
    meta: dict[str, str] = {}
    for line in parts[1].strip().splitlines():
        if ":" in line:
            key, value = line.split(":", 1)
            meta[key.strip()] = value.strip().strip('"')
    return meta


def check_skill() -> None:
    meta = frontmatter(SKILL)
    name = meta.get("name", "")
    description = meta.get("description", "")
    if name != SKILL.parent.name:
        fail(f"skill name '{name}' must match its folder '{SKILL.parent.name}'")
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", name or ""):
        fail("skill name must be lowercase, numbers, and single hyphens")
    if not 20 <= len(description) <= 1024:
        fail("skill description must be 20-1024 characters")
    if "use when" not in description.lower():
        fail("skill description must say when to use the skill")
    if meta.get("license") != "MIT":
        fail("skill frontmatter must declare license: MIT")
    if not SKILL.is_file():
        return
    canonical = SKILL.read_bytes()
    for mirror in SKILL_MIRRORS:
        if not mirror.is_file():
            fail(f"missing skill mirror: {mirror.relative_to(ROOT)}")
        elif mirror.read_bytes() != canonical:
            fail(f"skill mirror out of sync: {mirror.relative_to(ROOT)} (run scripts/sync.py)")


def check_commands() -> None:
    meta = frontmatter(COMMAND)
    if not meta.get("description"):
        fail("commands/publish.md needs a description")
    if "launchdeck" not in read(COMMAND):
        fail("commands/publish.md must reference the launchdeck skill")
    if not COMMAND.is_file():
        return
    for mirror in COMMAND_MIRRORS:
        if not mirror.is_file():
            fail(f"missing command mirror: {mirror.relative_to(ROOT)}")
        elif mirror.read_bytes() != COMMAND.read_bytes():
            fail(f"command mirror out of sync: {mirror.relative_to(ROOT)} (run scripts/sync.py)")
    oc_meta = frontmatter(OPENCODE_COMMAND)
    if not oc_meta.get("description"):
        fail(".opencode/command/publish.md needs a description")
    if oc_meta.get("agent") not in {"build", "plan"}:
        fail(".opencode/command/publish.md agent must be 'build' or 'plan'")
    if "launchdeck" not in read(OPENCODE_COMMAND):
        fail(".opencode/command/publish.md must reference the launchdeck skill")


def check_manifests() -> None:
    versions: dict[str, str] = {}
    for path in MANIFESTS:
        raw = read(path)
        if not raw:
            continue
        try:
            data = json.loads(raw)
        except json.JSONDecodeError as exc:
            fail(f"invalid JSON in {path.relative_to(ROOT)}: {exc}")
            continue
        if data.get("name") != "launchdeck":
            fail(f"{path.relative_to(ROOT)} name must be launchdeck")
        version = data.get("version")
        if not version:
            fail(f"{path.relative_to(ROOT)} needs a version")
        else:
            versions[path.relative_to(ROOT)] = version

    raw = read(MARKETPLACE)
    if raw:
        try:
            marketplace = json.loads(raw)
        except json.JSONDecodeError as exc:
            fail(f"invalid JSON in {MARKETPLACE.relative_to(ROOT)}: {exc}")
        else:
            if marketplace.get("name") != "launchdeck":
                fail("marketplace.json name must be launchdeck")
            plugins = [
                plugin
                for plugin in marketplace.get("plugins", [])
                if plugin.get("name") == "launchdeck"
            ]
            if not plugins:
                fail("marketplace.json must list the launchdeck plugin")
            else:
                versions[MARKETPLACE.relative_to(ROOT)] = plugins[0].get("version", "")

    match = re.search(r"## \[(\d+\.\d+\.\d+)\]", read(CHANGELOG))
    if match:
        versions["CHANGELOG.md"] = match.group(1)
    else:
        fail("CHANGELOG.md needs a version heading like '## [1.2.3]'")

    if len(set(versions.values())) > 1:
        fail(f"manifest versions differ: {versions}")


def check_portability() -> None:
    for path in [SKILL, *SKILL_MIRRORS]:
        if not path.is_file():
            continue
        lowered = path.read_text(encoding="utf-8").lower()
        for needle in ("opencode", "claude code", "codex"):
            if needle in lowered:
                fail(
                    f"agent-specific reference '{needle}' in {path.relative_to(ROOT)}; "
                    "keep the canonical skill agent-neutral"
                )
    for path in [SKILL, COMMAND, OPENCODE_COMMAND, AGENTS, README]:
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8")
        if re.search(r"[A-Za-z]:\\Users\\", text) or re.search(
            r"[A-Za-z]:\\PROJECTS\\", text
        ):
            fail(f"local absolute path found in {path.relative_to(ROOT)}")


def check_readme() -> None:
    text = read(README)
    if "launchdeck" not in text.lower():
        fail("README.md must mention LaunchDeck")
    for target in re.findall(r"\]\(([^)]+)\)", text):
        if target.startswith(("http://", "https://", "#", "mailto:")):
            continue
        if not (ROOT / target).exists():
            fail(f"README link target missing: {target}")
    for path in STALE_SCAN:
        if path.is_file() and "project-publisher" in path.read_text(
            encoding="utf-8", errors="ignore"
        ):
            fail(f"stale name 'project-publisher' in {path.relative_to(ROOT)}")


def main() -> int:
    check_skill()
    check_commands()
    check_manifests()
    check_portability()
    check_readme()
    if failures:
        print("FAILED:")
        for message in failures:
            print(f"  - {message}")
        return 1
    print("OK: portable skill, mirrors, commands, and manifests are valid")
    return 0


if __name__ == "__main__":
    sys.exit(main())
