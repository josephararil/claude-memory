---
name: notes
description: Sweep a repo's side-notes backlog — re-check open notes against current main, triage them with the user in one table, and turn the approved ones into a /build brief or a /plan. Also the single home of the side-notes format that /plan, /build and /orchestrate write. Use when the user types /notes, or asks to review, sweep or clean up side notes for a repo.
disable-model-invocation: true
---

# notes

Side notes are the things a session notices that are out of scope for its own work: bugs, dead or
duplicated code, weak formulas, UI gaps, doc drift, tooling problems. `/plan`, `/build` and
`/orchestrate` file them into one backlog per repo, in the format below; this skill is where they get
acted on. A sweep re-checks open notes against current main, triages them with the user, and turns
the approved ones into a `/build` brief or a `/plan`. Notes nobody sweeps stay open by design:
sweeping costs tokens and the user chooses when. The end-of-run nudge (§Contract › Nudge) is what
reminds them.

## Contract

### C1. Path and repo name
- File: `~/.claude/notes/<repo>.md`.
- `<repo>` is the folder name of the repo's main checkout, so a worktree files into the same place:
  `basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`
  (probe: run in `C:\Users\jharari\Documents\GitHub\yearly` → `yearly`).
- Outside a git repo, file no notes; list what you noticed in your final message instead.
- `~/.claude/notes/` sits in `~/.claude`, whose `.gitignore` is an allow-list that does not include
  `notes/`, so the files are never committed.

### C2. File layout
```markdown
# Side notes — <repo>

Repo: <absolute path of the main checkout>
Last sweep: never            ← /notes rewrites this line to `Last sweep: YYYY-MM-DD`
Index: `grep '^## N' <this file>`. Entries are never renumbered, reordered or deleted.

## N1 · <short title> · ROI High · open
- From: <plan-slug> [<session id>], YYYY-MM-DD
- What: <file, function or number>
- Why it matters: <failure it causes; "seen" or "found by reading" (latent)>
- Fix: <likely shape, files it touches>
- Seen again: <plan-slug> [<session id>], YYYY-MM-DD          (zero or more lines)
- Rechecked: YYYY-MM-DD, <holds|changed: one line>             (zero or more lines)
```
- **Heading = index.** `## N<k> · <title> · ROI <High|Medium|Low|unrated> · <status>`, separated by
  ` · ` (space, U+00B7, space). Status is the last field, so `grep '· open$'` works.
- **IDs:** `N` + integer, per file, starting at 1. Next ID = highest existing + 1, computed from the
  headings immediately before appending. Never reuse or renumber.
- **Append only.** New entries go at the end of the file. Never rewrite, sort or reorder the file.
  The only in-place edits allowed: a heading's status field, the `Last sweep:` line, and adding
  `Seen again:` / `Rechecked:` lines or correcting What/Why/Fix during a sweep.

### C3. Status vocabulary (exact strings)
| Status | Meaning |
|---|---|
| `open` | Not acted on |
| `needs plan` | Real, but too big for a direct `/build`; still counts as open |
| `fixed #<PR>` | A merged PR fixed it, e.g. `fixed #41` |
| `dropped: <reason>` | Won't do, or no longer holds, e.g. `dropped: no longer holds (checked 2026-12-14)` |

"Open notes" everywhere means status `open` or `needs plan`.

### C4. Who writes
- Writers: a `/plan` session; a `/build` orchestrator; under `/orchestrate`, the builder for the
  session (one runs at a time) and the orchestrator itself in Phases 5–7; a `/notes` sweep.
- **Subagents never write the notes file.** They report observations in their hand-back; the writer
  above files them.
- `From:` names the plan slug (and the session id under `/orchestrate`, e.g. `split-purchase S3`).
  With no plan (direct `/build`, or `/plan` §0 triage), use a short task slug.

### C5. Filing rule: match before you append
Before filing, read the open headings (`grep '^## N' <file> | grep -E '· (open|needs plan)$'`).
- Same file/function **and** same failure as an open entry → add a `Seen again:` line to it. No new entry.
- Same as an entry that is `fixed #<PR>` → new entry whose Why starts `Regression of N<k>:`.
- Otherwise → new entry. Each entry must be actionable cold, by a session with no memory of this one.
- Not a substitute for a plan's Out of scope: Out of scope holds things deliberately cut from this
  feature; notes hold everything else you happened to see.

### C6. "This run's notes"
Entries whose `From:` or any `Seen again:` line names the current plan slug. "Older notes" = open
notes that are not this run's.

### C7. Closing notes
A plan that takes on a note names its ID in its Completion checklist (`closes N7 → Task 3`). The
build sets that heading's status to `fixed #<PR>` after its PR merges. Under `/orchestrate`, the
builder does this as part of shipping.

### Nudge
End of `/orchestrate` and standalone `/build`. Compute from headings plus one grep; never read every
entry. Print **one** line if any signal fires, naming the signal(s):
> *Notes: <reason>. Consider `/notes <repo>` in a fresh session.*

| # | Signal | Check |
|---|---|---|
| 1 | An **older** note was seen again during this run | a `Seen again:` line naming this slug sits under an entry whose `From:` is another slug |
| 2 | **3 or more older open High** notes | headings `· ROI High · (open|needs plan)$` not from this run |
| 3 | **3 or more older open notes cite a file this run changed** | for each path in `git diff --name-only <run base>..origin/main`, `grep -c` the path in the notes file's `What:` lines of older open entries; sum ≥ 3. Run base: the checkpoint's `base:` SHA (`/orchestrate` run checkpoint, or `/build` checkpoint) |
| 4 | **Sweep overdue** | `Last sweep:` is `never` or older than 30 days, **and** 15 or more open notes |

No signal → print nothing about the nudge. Never run the sweep from `/orchestrate` or `/build`.

## Sweep

`/notes [repo] [all]`

1. **Resolve the repo.** Argument = repo name (file `~/.claude/notes/<name>.md`); none → current
   repo by C1. Missing file → say so, stop. Read the file's `Repo:` path; `git pull` on main there.
2. **List open notes** from headings (C3).
3. **Pick the re-check set:** open High. With `all`: every open note.
4. **Re-check with readers.** `sonnet-medium` agents, read-only, at most 4 in parallel, each given
   ≤ 10 entries (verbatim), grouped so entries citing the same files share a reader, plus the repo
   path. Each returns per ID: `holds` | `fixed` | `changed`, with `file:line` evidence and one
   line. Readers never write the notes file and launch no subagents.
5. **Judge.** For every `fixed` verdict, open the cited lines yourself before accepting it. Then:
   fixed → status `dropped: no longer holds (checked YYYY-MM-DD)`; changed → correct What/Why/Fix
   in place and add `Rechecked: YYYY-MM-DD, changed: <line>`; holds → add
   `Rechecked: YYYY-MM-DD, holds`.
6. **Triage table.** One row per open note in the re-check set (with `all`, every open note):
   ID, title, ROI, verdict, recommendation — `fix now` / `needs plan` / `drop` / `leave open`.
   Ask once; apply the user's edits to the table. Change nothing until they answer.
7. **Apply.** `drop` → `dropped: <user's reason or "not wanted">`. `needs plan` → that status.
   `fix now` rows stay `open`; if together they pass `/plan` §0 triage, output one `/build` brief
   line naming the IDs; otherwise output one `/plan` line naming them. Do not build in this
   session. Rewrite `Last sweep:` to today.
8. **Report:** counts (re-checked, dropped, needs plan, fix now), and the line to paste.

## Rules

- The sweep never fixes code. It re-checks, triages and hands off to `/build` or `/plan`.
- Never renumber, reorder or delete entries (C2).
- Readers never write the notes file and launch no subagents. Only the sweeping session writes it.
