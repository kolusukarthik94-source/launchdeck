# opencode-project-publisher

One opencode command that publishes a project to GitHub and announces it on LinkedIn, one phase at a time (never both at once).

## What it does

1. **Preflight** — verifies it's a git repo, checks `origin`, `git status` and `gh auth status`, then reads your README/manifest and summarizes the project.
2. **Approval gate 1** — you give the green light.
3. **GitHub phase** — writes/fixes the README, checks for secrets, commits, pushes (or creates the repo if no remote), optional release.
4. **LinkedIn phase** — uses `linkedin-post-writer` to draft a launch post from the project info + repo URL.
5. **Approval gate 2** — you approve the exact draft.
6. Publishes and prints both URLs.

Each phase has one approval gate. If a phase fails, it stops and reports instead of continuing silently.

## Install

### Global (works in every project)

Copy the folders into your opencode global config:

Windows (PowerShell):
```powershell
Copy-Item -Recurse .\.opencode\skills\project-publisher "$env:USERPROFILE\.config\opencode\skills\"
Copy-Item .\.opencode\command\publish.md "$env:USERPROFILE\.config\opencode\command\"
```

macOS / Linux:
```bash
cp -r .opencode/skills/project-publisher ~/.config/opencode/skills/
cp .opencode/command/publish.md ~/.config/opencode/command/
```

Then restart opencode.

### Project-local

Copy the whole `.opencode/` directory into your project root and restart opencode.

## Use

Open any git repo in opencode and run:

```
/publish
```

Or just say "publish my project" — the skill should trigger on its own.

## Requirements

- `git` and the `gh` CLI, authenticated with `gh auth login`.
- The `linkedin-post-writer` skill (from the linkedin-skills bundle) for the announcement post.
- For LinkedIn auto-post: `PUBLORA_API_KEY` and `LINKEDIN_PLATFORM_ID` in `~/.config/opencode/skills/linkedin-skills/.env`. Without a key, the skill falls back to Tier 0: it hands you a copy-paste draft instead of posting for you.

## Files

| Path | Purpose |
| --- | --- |
| `.opencode/skills/project-publisher/SKILL.md` | The publish workflow |
| `.opencode/command/publish.md` | The `/publish` trigger |
