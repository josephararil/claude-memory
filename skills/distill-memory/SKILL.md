---
name: distill-memory
description: Empty the current repo's Claude memory inbox into git — sort each memory into docs/, the repo CLAUDE.md, a docs/claude-gotchas.md file, or keep/delete it, get one approval, then ship the PR. Use when the user types /distill-memory or asks to distill, promote or clean up a repo's memories.
disable-model-invocation: true
---

Memory is an inbox. Anything that has proven itself moves into git, where it is visible, reviewed and on every machine. This skill does one repo per run.

## 1. Find the memories

- `git pull` on main first (global §5).
- The memory folder is `~/.claude/projects/<slug>/memory/`, where `<slug>` is the repo's absolute path with every character that isn't a letter or digit replaced by `-` (`C:\Users\jharari\Documents\GitHub\yearly` → `C--Users-jharari-Documents-GitHub-yearly`). If the session runs in a worktree, also check the slug of the main checkout's path; worktree paths can have their own folder.
- Read `MEMORY.md` and every note it links. Ignore `archive/` (never loaded) unless the user asks.
- If the folder is missing or empty, say so and stop.

## 2. Sort each memory

| Kind | Destination |
|---|---|
| How the system works, product intent, design decisions | `docs/` — the existing file that covers the area; a new file only if none does |
| A short rule Claude must follow every session in this repo to avoid a silent mistake | Repo `CLAUDE.md`, one or two lines, in the section it belongs to |
| A tool/environment gotcha too long to load every session | `docs/claude-gotchas.md` (create if absent) as its own `##` section, plus one pointer line in `CLAUDE.md` under a "Gotchas (read when relevant)" list: `- <trigger>: see docs/claude-gotchas.md#<anchor>` |
| Already covered by the global `~/.claude/CLAUDE.md`, the repo CLAUDE.md or docs | Delete; name where it's covered |
| Stale: describes finished work, open PR status, a retired tool, or contradicts a newer memory | Delete; say why in a few words |
| Personal or household detail (people's health, family, finances), or a fact about the user that isn't about this repo | Keep in memory. Never commit it, even to a private repo, unless the user says so |

Before writing, check the target: the fact may already be in `docs/` or `CLAUDE.md`. Merge, don't duplicate. Facts that contradict the code win for the code: verify against the current tree and drop what no longer holds.

## 3. Get one approval

Show one table, one row per memory: memory name → destination (file + section) → one-line reason. Below it, list any memory you could not classify. Ask once. Change nothing until the user answers; apply their edits to the table.

## 4. Apply

- Branch `chore/distill-memory-<yyyy-mm-dd>`.
- Write in each file's existing style. `docs/` is dense and evergreen: no dates of when Claude learned it, no "was X, now Y", no session ids. Keep the **why** when it prevents a repeat mistake.
- `CLAUDE.md` additions stay short; detail goes to docs (global §6).
- Delete the moved and dropped memory files, and rewrite `MEMORY.md` so it lists exactly the notes that remain. If none remain, delete `MEMORY.md` too.
- Verify: every `MEMORY.md` link resolves, no memory file is unindexed, and `grep` finds each moved fact at its destination.

## 5. Ship

Follow the global git workflow: commit (subject + short body naming what moved where), push, open the PR, merge it. Memory files live outside git, so they don't appear in the diff; list them in the commit body.

Report in one table: moved / kept / deleted counts, the PR number, and the memories kept and why.
