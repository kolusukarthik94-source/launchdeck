---
name: launchdeck
description: Publish a project to GitHub and announce it on LinkedIn in one sequential workflow. Use when the user wants to ship, publish, or release a project, push code and post about it, or "publish my project everywhere". Runs the GitHub phase first, then the LinkedIn phase, one at a time, with an approval gate before each. Composes with linkedin-post-writer for the announcement. Not for writing a LinkedIn post alone (use linkedin-post-writer) or GitHub-only work (use git/gh directly).
license: MIT
---

# LaunchDeck

Publish the project in the current working directory to GitHub, then announce it on LinkedIn.

Two phases, run **sequentially, never in parallel**. Finish and confirm Phase 1 before starting Phase 2. Each phase has one approval gate. The workflow uses only git, the shell, and `gh`, so it runs the same in any agent.

## Global rules

- **Folder scope.** Operate only on the current working directory. The cwd must be the git repo root, not a subfolder and not inside a parent repo. Verify with `git rev-parse --show-toplevel`; normalize both paths (absolute path, separators, and case on Windows) before comparing, and stop if they differ. Never `cd` outside the project folder, never use `git -C` on another path, and never stage or push files from anywhere else.
- **No destructive git.** Never force-push, never rewrite history, never use `--no-verify`, and never delete branches or tags you did not create in this run.
- **No secrets.** Refuse well-known secret files: `.env`, `.env.*`, `*.pem`, `*.key`, `*.p12`, `*.pfx`, `id_rsa*`, `id_ed25519*`, `.aws/`, `.npmrc`, `.pypirc`, `credentials*`. Treat a tracked secret as a stop condition: adding it to `.gitignore` does not untrack it and does not remove it from earlier commits. Never commit a secret file and never push a commit that contains one. Scan staged content for private-key blocks and live-token prefixes; if a match is not an obvious placeholder in docs or tests, unstage it and stop.
- **No silent publishing.** Never post to LinkedIn without explicit approval of the exact draft text.
- **Fail closed.** If a step fails, stop and report. Do not continue to the next phase.
- **Use `gh`** for GitHub operations. It must be installed and authenticated.

## Secret gate

Run this gate during preflight and again immediately before every push. It must pass before any commit leaves the machine.

1. List tracked paths with `git ls-files` and compare them against the secret patterns above. A match is a failure even when the file is ignored now. Remember that `git rm --cached <file>` stops future tracking but leaves the file in history.
2. Determine the commits that would be pushed. Resolve the actual push destination from the publish step (`git push -u origin <current-branch>`), then scan that destination: use `origin/<current-branch>..HEAD` when the remote branch exists, or every commit reachable from `HEAD` for a brand-new remote. Do not substitute a configured upstream (`@{u}`) or an unrelated remote for the destination being pushed to. If the branch is unborn, there are no commits to scan.
3. Inspect those commits for the secret file patterns, private-key blocks, and live-token prefixes, including paths and diff content (for example `git log --format= --name-only <range>` and `git log -p --no-ext-diff --no-textconv <range>`). Also scan the current tracked tree, because a secret committed earlier is still exposed even when it is outside the range.
4. If anything matches, stop before committing or pushing. Do not delete the file, rewrite history, or force-push on your own. Tell the user to rotate the exposed credential, remove the file from tracking, and clean the historical commits with a dedicated history-rewrite tool or restart from a clean repository. Resume only after the user confirms the cleanup.
5. Record the range that passed and include the result in the preflight summary.

## Preflight (before Phase 1)

Run from the project root:

1. `git rev-parse --show-toplevel` - confirm the cwd is the repo root after normalizing paths. If git reports no repository, ask before running `git init`. If the cwd is a subfolder, stop and ask the user to reopen at the repo root.
   - If git reports `detected dubious ownership` (common on external or removable drives), do not change global git config yourself. Give the user the exact command - `git config --global --add safe.directory <toplevel>` - and stop.
2. Check the branch state. `git symbolic-ref --quiet --short HEAD` prints the current branch; if it fails, the repository is in detached HEAD state, so stop and ask the user to check out a branch. Then run `git rev-parse --verify --quiet HEAD` to test for a first commit. If that fails, the branch is unborn (a fresh `git init`): keep the branch name and continue. Do not report detached HEAD and do not run commands that require a commit, such as `git log` or `git diff HEAD`.
3. `git remote -v` - record the `origin` URL, if any.
4. `git status --short` - list what would be committed and surface likely secrets before staging.
5. Run the secret gate. If it fails, stop.
6. `gh auth status` - if it fails, stop and tell the user to run `gh auth login`.
7. Confirm that `linkedin-post-writer` is available in your skill set and that the files its `SKILL.md` references (shared references, scripts, and helper skills) are present. The LaunchDeck installers do not install it, and copying only its `SKILL.md` is not enough. If it is missing or incomplete, stop before Phase 1 and offer either installing it from https://github.com/sergebulaev/linkedin-skills or an explicitly approved draft-only fallback where you write the announcement yourself without it. Do not commit or push until the user decides.
8. Read the project: `README.md` plus whichever manifest exists (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `pom.xml`, `requirements.txt`). Summarize name, one-line description, stack, and what is new or changed.

Show the summary, the branch state (including an unborn branch), the secret gate result, and the LinkedIn dependency choice. Ask for the green light before changing anything. **Approval gate 1.**

## Phase 1 - GitHub

1. If there is no README, or it is thin, write a concise `README.md`: what the project is, why, stack, how to run, usage. Keep it accurate to the code.
2. Stage from the repo root only: `git add -A`. Never add a parent, sibling, or absolute path outside the cwd.
3. Verify what is actually staged with `git diff --cached --name-only`. Unstage anything outside the cwd or matching the secret rules, re-scan the staged content, then commit: `git commit -m "<imperative summary of what shipped>"`. If there is nothing to commit, say so and continue; never create an empty commit. Immediately after committing, run the secret gate again against the commits that would be pushed, including the new commit; if it fails, do not push and stop.
4. Publish:
   - **Origin exists:** `git push -u origin <current-branch>`.
   - **No origin:** derive a repo name from the folder, ask public or private, then `gh repo create <name> --<public|private> --source=. --remote=origin --push`.
   - **Push fails:** diagnose before retrying. On 404/permission errors, check whether the repo exists (`gh repo view <owner>/<name>`), then offer to create it or fix the remote (`git remote set-url origin <url>`) and wait for the user. On non-fast-forward, offer `git pull --rebase` only with consent and never force-push. On auth errors, ask the user to run `gh auth login`.
5. **Optional release, only if the user asked.** Choose the version with the user (default `v0.1.0` only when no tags exist), confirm it does not already exist (`git tag --list <version>`), then tag, push the tag, and create the release:
   `git tag -a <version> -m "<version>"` then `git push origin <version>` then `gh release create <version> --generate-notes --title "<version>"`.
6. Capture the repo URL (`gh repo view --json url --jq .url`) and the commit SHA (`git rev-parse --short HEAD`). Confirm Phase 1 is done.

## Phase 2 - LinkedIn

Only after Phase 1 is confirmed.

1. If the dependency check passed, invoke the `linkedin-post-writer` skill with this raw material: project name, one-line description, stack, what is new, the GitHub URL, and the commit or release context. Frame it as a build-in-public / project-launch post with the hook in the first 210 characters. Keep the user's voice; mark unsupported opinions `[MY TAKE]`. If the user chose the draft-only fallback, write the draft yourself with the same inputs and constraints; do not claim that the other skill's checks ran.
2. Show the draft and **wait for explicit approval** ("post", "yes", or edits). Do not call any publishing API before approval. **Approval gate 2.**
3. On approval, publish by following that skill's documented publish step exactly; do not invent API calls or code. If Publora is configured for the `linkedin-post-writer` skill, let that skill publish. Put the GitHub link in the first comment when the skill's reach rules advise it; otherwise keep it in the body.
4. If no Publora key is configured (Tier 0), do not invent a publish path: deliver a copy-paste block for `https://www.linkedin.com/feed/` and explain once how to enable auto-posting.
5. Capture the LinkedIn post URL when one exists.

## Final report

Print a short summary:

- GitHub: <repo URL> (commit `<short sha>`, release `<tag>` if created)
- LinkedIn: <post URL> or "draft only - paste manually"
- Secret gate: <range checked>
- Anything skipped, and why.
