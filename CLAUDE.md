@AGENTS.md

## Claude Code specifics

- The project skill is `.claude/skills/launchdeck/SKILL.md`, a mirror of `skills/launchdeck/SKILL.md`. Edit the canonical file, then run `python scripts/sync.py`.
- `/publish` comes from `commands/publish.md` when the plugin is installed, or `.claude/commands/publish.md` when the project files are used directly.
- Install as a plugin:
  - `/plugin marketplace add kolusukarthik94-source/launchdeck`
  - `/plugin install launchdeck@launchdeck`
- Validate before committing: `python scripts/validate.py`.
