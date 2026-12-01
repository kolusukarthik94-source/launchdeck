---
name: project-publisher
description: Publish a project to GitHub and announce it on LinkedIn in one sequential workflow. Use when the user wants to ship/publish/release a project, push code and post about it, or "publish my project everywhere". Runs GitHub phase first, then LinkedIn phase, strictly one at a time. Composes with linkedin-post-writer for the announcement post. Not for writing a LinkedIn post alone (use linkedin-post-writer) or for GitHub-only work (use git/gh directly).
---

# Project Publisher

Publish the project in the current working directory to GitHub, then announce it on LinkedIn.

Two phases, run **sequentially, never in parallel**. Finish and confirm Phase 1 before starting Phase 2. Each phase has one approval gate.

## Global rules

- **Folder scope:** operate only on the current working directory. The cwd must be the git repo root, not a subfolder or a parent repo. Verify with `git rev-parse --show-toplevel` and compare it to the cwd; if they differ, stop and ask the user to run the command from the repo root. Never `cd` outside the project folder, never use `git -C` on another path, and never stage or push files from anywhere else.
- Never force-push, never rewrite history, never use `--no-verify`.
- Never stage or commit secrets. Check `git status --short` and refuse files such as `.env`, `*.pem`, `*.key`, `credentials*`, `*token*`, `.aws/`, unless the user explicitly says otherwise. Respect `.gitignore`; if a secrets file is not ignored, add it to `.gitignore` first.
- Never publish to LinkedIn without explicit approval of the exact draft text.
- If anything fails, stop and report. Do not continue to the next phase silently.
- Use `gh` for GitHub operations (it must be installed and authenticated via `gh auth status`).

## Preflight (both phases)

Run from the current folder, which must be the project root:

1. `git rev-parse --show-toplevel` — confirm the cwd is the git repo root (compare the result to the cwd). If git reports no repo, ask before running `git init` in the cwd. If the cwd is a subfolder of a repo, stop and tell the user to run from the repo root.
2. `git remote -v` — record the `origin` URL (or note that none exists).
3. `git status --short` — record what will be committed.
4. `gh auth status` — confirm GitHub auth works. If it fails, stop and tell the user to run `gh auth login`.
5. Read the project to understand it: `README.md`, plus whichever manifest exists (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `pom.xml`, `requirements.txt`). Summarize: name, one-line description, tech stack, what is new/changed.

Report this summary to the user and ask for the green light before mutating anything.

## Phase 1 — GitHub

1. If there is no README or it is thin, write a concise `README.md`: what the project is, why, stack, how to run, and usage. Keep it accurate to the code.
2. Confirm no secrets are staged (see Global rules), then stage only files inside the cwd: `git add -A` from the repo root (or specific paths the user named). Never add files from a parent, sibling, or absolute path outside the cwd.
3. Commit with a clear message: `git commit -m "<imperative summary of what shipped>"`.
4. Publish:
   - If `origin` exists: `git push -u origin <current-branch>`.
   - If no `origin`: ask public or private, then `gh repo create <name> --<visibility> --source=. --remote=origin --push`.
5. (Optional, only if the user asked for a release) Tag and release: `gh release create v0.1.0 --generate-notes --title "v0.1.0"`.
6. Capture the repo URL (`gh repo view --json url -q .url`) and the commit SHA. Confirm Phase 1 is done.

## Phase 2 — LinkedIn

Only after Phase 1 is confirmed.

1. Invoke the `linkedin-post-writer` skill with this raw material: project name, one-line description, stack, what is new, the GitHub URL, and the commit/release context. Frame it as a build-in-public / project-launch post with a hook in the first 210 chars. Keep the user's voice; mark unsupported opinions as `[MY TAKE]`.
2. Show the draft to the user and **wait for explicit approval** ("post", "yes", or edits). Do not call any publish API before approval.
3. On approval, publish using the linkedin-post-writer skill's own publish step (Publora `lib.publish(kind="post", ...)` when a `PUBLORA_API_KEY` is configured). Put the GitHub link in the first comment if the skill's reach rules advise it; otherwise include it in the body.
4. If no Publora key is configured (Tier 0), skip auto-post and deliver a copy-paste block with the target LinkedIn URL, and tell the user once how to enable auto-post (Publora API key in `.env`).
5. Capture the resulting LinkedIn post URL.

## Final report

Print a short summary:

- GitHub: <repo URL> (commit `<short sha>`, release `<tag>` if created)
- LinkedIn: <post URL or "draft only — paste manually">
- Anything that was skipped and why.
