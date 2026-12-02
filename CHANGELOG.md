# Changelog

All notable changes to LaunchDeck are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.1.0] - 2026-12-02

### Added

- Portable Agent Skills layout: canonical `skills/launchdeck/SKILL.md`, with discovery mirrors in `.agents/skills/` and `.claude/skills/`.
- `AGENTS.md` and `CLAUDE.md` for repository-wide agent instructions.
- Claude Code plugin manifests (`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`) and a Codex plugin manifest (`.codex-plugin/plugin.json`).
- Install scripts for Windows and macOS/Linux, with global and project scope.
- Repository validator and GitHub Actions workflow; mirrors are checked for drift and the installer is smoke-tested.
- MIT license.

### Changed

- Renamed the skill from `project-publisher` to `launchdeck` to match the repository and avoid duplicate skill IDs.
- Commands no longer hardcode an install path, so the same command works for global and project installs.
- README rewritten around multi-agent installation.

### Fixed

- Repo-root detection now normalizes Windows separators and case before comparing paths.
- Documented recovery for git "dubious ownership" errors on external drives.
- Secret scanning now runs before staging and again on the staged diff; dropped the over-broad `*token*` pattern.
- Push failures are diagnosed (missing repo, auth, non-fast-forward) instead of retried blindly.
- Release step no longer hardcodes `v0.1.0` or fails when the tag already exists.
- LinkedIn phase defers to `linkedin-post-writer`'s documented publish flow instead of an invented API call.

## [1.0.0] - 2026-12-01

Initial release: sequential GitHub-then-LinkedIn publishing with an approval gate before each phase.
