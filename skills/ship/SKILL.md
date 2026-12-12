---
name: ship
description: Ship a feature — branch, implement, verify in browser, update CLAUDE.md, open PR
argument-hint: [feature description]
allowed-tools: [Read, Edit, Write, Bash, Glob, Grep]
---

# ship

Ship a feature: branch → implement → verify → update CLAUDE.md → PR.

## Steps

1. **Branch** — create a feature branch from main. Never commit directly to main.
2. **Implement** — make the requested change.
3. **Verify** — start the dev server if needed, hard-refresh to bust PWA cache, confirm the change looks correct in the browser preview.
4. **Update docs** — if the change affects architecture, conventions, or new screens/services, update the doc the project's CLAUDE.md names for that area (CLAUDE.md itself if it names none), on the same branch.
5. **PR** — commit all changes and open a pull request with a clear title and description of what changed and why.
6. **Merge** — merge to main yourself (`gh pr merge <n> --squash --delete-branch`); this is authorized in every repo. Report the PR number so the user can revert.

## Rules

- If no feature description was given, ask before starting.
- Never skip cache-busting during verification (hard-refresh or service worker update).
- Always open a PR at the end; do not leave work on a branch without a PR.
- Get the title and body right on `gh pr create`. Do not spend turns amending PR metadata afterwards — `gh pr edit` often fails on the deprecated `projectCards` field, and the commit messages are the record that actually gets read. If scope grows after the PR is open, add a commit rather than editing the body.
