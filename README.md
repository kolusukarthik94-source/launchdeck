# 🚀 LaunchDeck

[![validate](https://github.com/kolusukarthik94-source/launchdeck/actions/workflows/validate.yml/badge.svg)](https://github.com/kolusukarthik94-source/launchdeck/actions/workflows/validate.yml)

Ship a project to GitHub, then announce it on LinkedIn. One command, two phases, one at a time, never both at once.

LaunchDeck is a portable agent skill. It follows the [Agent Skills](https://agentskills.io/specification) standard, ships an `AGENTS.md`, and includes Claude Code and Codex plugin manifests, so it works in opencode, Claude Code, Codex, Cursor, Gemini CLI, GitHub Copilot, and any other agent that reads `skills/*/SKILL.md`, `.agents/skills/`, or `.claude/skills/`.

## 🎯 What it does

| Stage | Action | Gate |
| --- | --- | --- |
| Preflight | Confirms the cwd is the repo root, checks the branch state, `origin`, `git status`, secret history and `gh auth`, confirms the LinkedIn writer dependency, reads the README/manifest, and summarizes the project | Approval gate 1 |
| 1. GitHub | Writes or fixes the README, scans tracked files and outgoing commits for secrets, commits, pushes (or creates the repo), optional release | - |
| 2. LinkedIn | Drafts a launch post with `linkedin-post-writer`, waits for approval, then publishes or hands you a copy-paste draft | Approval gate 2 |
| Report | Prints the repo URL, commit, secret-gate range, and post URL | - |

If a phase fails, LaunchDeck stops and reports instead of continuing silently. It never force-pushes, never rewrites history, and refuses to publish when a tracked file or an outgoing commit contains a secret. `.gitignore` alone is not treated as cleanup, because it does not untrack a file or erase earlier commits.

## 🤝 Works with your agent

| Agent | How it loads | Invoke |
| --- | --- | --- |
| Any Agent Skills client | `npx skills add`, `gh skill install`, or `.agents/skills/` | ask "publish my project" |
| opencode | `.agents/skills/`, global install, or the bundled `/publish` command | `/publish` or natural language |
| Claude Code | `.claude/skills/` or the plugin | `/publish` or natural language |
| Codex | `.agents/skills/` (project and `~/.agents/skills/`) | `$launchdeck` or natural language |
| Cursor | `.agents/skills/` or `.cursor/skills/` (also reads `.claude/skills/`) | `/launchdeck` or natural language |
| Gemini CLI | `.agents/skills/` or `.gemini/skills/` | `/skills`, then choose launchdeck |
| GitHub Copilot | `.agents/skills/`, `.github/skills/`, or `.claude/skills/` | natural language |
| Windsurf / Devin | `AGENTS.md` plus the shared skills path | natural language |

## 📦 Install

### 1. Skills CLI (recommended, supports every Agent Skills client)

Requires Node.js 22.20 or later:

```bash
npx skills add kolusukarthik94-source/launchdeck --skill launchdeck
```

Add `-g` to install for every project, or pick agents explicitly, for example `-a opencode -a claude-code`.

### 2. GitHub CLI

```bash
gh skill install kolusukarthik94-source/launchdeck launchdeck
```

### 3. Claude Code plugin

```text
/plugin marketplace add kolusukarthik94-source/launchdeck
/plugin install launchdeck@launchdeck
```

### 4. Install script (clone the repo first)

Windows (PowerShell):

```powershell
.\scripts\install.ps1                  # global: ~/.agents, ~/.claude, ~/.config/opencode
.\scripts\install.ps1 -Scope project -Target "E:\path\to\your-project"
```

macOS / Linux:

```bash
./scripts/install.sh                   # global
./scripts/install.sh --scope project --target /path/to/your-project
```

Project installs need the target project root. Do not run a project install from the LaunchDeck clone without `--target`; pass the project you want to publish.

Both installers copy the skill and the `/publish` command adapters, and are safe to run again. If a `/publish` command already exists with different content, the installer stops before changing anything; re-run with `-Force` (PowerShell) or `--force` (Bash) to replace it. If a source and destination resolve to the same file, the copy is skipped instead of failing; using an explicit project target remains the intended route.

### 5. Manual copy

Put `skills/launchdeck/` where your agent looks for skills:

- Shared standard: `.agents/skills/` in a project, or `~/.agents/skills/` globally.
- Claude Code: `.claude/skills/` in a project, or `~/.claude/skills/` globally.
- opencode: `.opencode/skills/` in a project, or `~/.config/opencode/skills/` globally.

## ▶️ Use

Open any git repository and ask in plain language, for example "publish this project" or "ship it to GitHub and announce it". Where a `/publish` command is installed, you can run that instead.

The skill asks for approval before it changes anything, commits and pushes, then drafts the LinkedIn post and asks for approval again before publishing.

## 🧩 Requirements

- `git` and the [GitHub CLI](https://cli.github.com/) (`gh auth login`).
- The [`linkedin-post-writer`](https://github.com/sergebulaev/linkedin-skills) skill for the announcement post. Install it into the same agent before first use, including its shared references and scripts; copying only its `SKILL.md` is not enough. See that repository's install guide. LaunchDeck checks for it during preflight and stops before publishing code if it is missing, so you can install it or approve a draft-only fallback.
- Optional: a Publora API key for the LinkedIn skill's auto-posting. Without one, LaunchDeck hands you a copy-paste draft.

## 🗂️ Repository layout

```text
skills/launchdeck/SKILL.md        canonical Agent Skills definition
.agents/skills/launchdeck/        mirror for shared agent discovery
.claude/skills/launchdeck/        mirror for Claude Code discovery
.claude-plugin/                   Claude Code plugin and marketplace manifests
.codex-plugin/                    Codex plugin manifest
commands/publish.md               Claude Code plugin command
.claude/commands/publish.md       Claude Code project command mirror
.opencode/command/publish.md      opencode command adapter
scripts/sync.py                   rebuild mirrors from the canonical files
scripts/validate.py               structure, mirror, and manifest validation
scripts/install.ps1               Windows installer
scripts/install.sh                macOS/Linux installer
AGENTS.md                         agent instructions for this repository
CLAUDE.md                         Claude Code entry point that imports AGENTS.md
```

## 🛠️ Development

- Edit only the canonical files: `skills/launchdeck/SKILL.md` and `commands/publish.md`.
- Use Python 3.12 for the maintenance scripts.
- Rebuild the mirrors with `python scripts/sync.py`, or check them without writing with `python scripts/sync.py --check`.
- Validate with `python scripts/validate.py`; CI runs the same check plus installer smoke tests on Linux and Windows, including overwrite protection and self-install handling.
- Version bumps live in the plugin manifests and `CHANGELOG.md` and must stay in sync.

## 📄 License

MIT. See [LICENSE](LICENSE).
