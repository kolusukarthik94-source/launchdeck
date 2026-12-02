# LaunchDeck repository guide

LaunchDeck is a portable agent skill that ships a project to GitHub, then announces it on LinkedIn, one approved phase at a time. It follows the Agent Skills standard (`skills/<name>/SKILL.md`) and works in any agent that reads `skills/`, `.agents/skills/`, `.claude/skills/`, or `AGENTS.md`.

## Source of truth

- Canonical skill: `skills/launchdeck/SKILL.md`. Never edit a mirror directly.
- Mirrors, committed so the repo works as soon as it is cloned:
  - `.agents/skills/launchdeck/SKILL.md` - shared by opencode, Codex, Cursor, Gemini CLI, GitHub Copilot, and other Agent Skills clients.
  - `.claude/skills/launchdeck/SKILL.md` - Claude Code.
- Canonical command: `commands/publish.md`. Mirror: `.claude/commands/publish.md`. The opencode adapter is `.opencode/command/publish.md`.
- After editing the canonical skill or command, run `python scripts/sync.py` and commit the mirrors with it.
- The version lives in `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `.codex-plugin/plugin.json`, and `CHANGELOG.md`. Keep them in lockstep; bump the minor version for behavior changes and the patch version for fixes.

## Rules for agents working here

- Keep the canonical `SKILL.md` agent-neutral. No opencode-, Claude-, or Codex-specific instructions in it; put those in the matching adapter.
- Validate before committing: `python scripts/validate.py`.
- Never hardcode local absolute paths (for example a Windows drive path or a home-directory path) in committed files.
- The published skill must always: stay inside the repository root, never force-push, never commit secrets, never push commits that contain them, and never post to LinkedIn without explicit approval of the exact draft.
- Installers must skip same-file copies, refuse to overwrite a different existing `/publish` command without an explicit force flag, and never leave a partial install behind.

## Layout

```text
skills/launchdeck/SKILL.md        canonical Agent Skills definition
agents/skills/launchdeck/         mirror discovered by most agents
.claude/skills/launchdeck/        mirror for Claude Code
.claude-plugin/                   Claude Code plugin + marketplace manifests
.codex-plugin/                    Codex plugin manifest
commands/publish.md               Claude Code plugin command
.claude/commands/publish.md       Claude Code project command mirror
.opencode/command/publish.md      opencode command adapter
scripts/sync.py                   rebuild mirrors from the canonical files
scripts/validate.py               structural and drift validation
scripts/install.ps1               Windows installer
scripts/install.sh                macOS/Linux installer
.github/workflows/validate.yml    CI: validation + installer smoke tests (Linux and Windows)
AGENTS.md                         this file
CLAUDE.md                         imports this file
```

(The tree omits the leading dots on the mirror paths for readability; the real paths are `.agents/skills/` and `.claude/skills/`.)

## Commands

- Rebuild mirrors: `python scripts/sync.py`
- Check mirrors only: `python scripts/sync.py --check`
- Validate everything: `python scripts/validate.py`
