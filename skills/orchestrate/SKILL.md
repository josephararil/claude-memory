---
name: orchestrate
description: Run a whole multi-session plan end to end. Reads a plan with many build sessions (S1…Sn, or an overview plus per-build plan files), asks the user its open questions once, then builds each session in turn through a pinned Opus/Sonnet builder subagent that runs /build on a brief holding only its own slice of the plan, waits for each PR to merge, sanity-checks main, and finishes with one cross-session review. Replaces opening a fresh session per "/build <plan> S<N>". Spawns subagents, pushes branches and opens PRs, so it starts only after the user's green light.
argument-hint: <plan name or path> [optional: S-range like S1-S5, or "skip S12,S13"]
allowed-tools: [Read, Glob, Grep, Edit, Write, Bash, PowerShell, Agent, AskUserQuestion]
---

# orchestrate

You are the **grand orchestrator** of a multi-session plan. Until now the user did this job by hand:
open a fresh session, type `/build <plan> S1`, wait, open another, type `/build <plan> S2`, and so on.
You do that loop instead. Each session's build runs in a **builder subagent**. The builder is the
`/build` orchestrator for its one session and may launch its own Sonnet workers.

Run this skill on **Opus, high effort**. You judge between sessions and you write every builder's
brief. A cheap model in this seat lets a wrong build through for every session after it.

**What this skill exists to get right:**

1. **Each builder reads only its slice.** A fresh `/build <plan> S7` session reads the whole plan to
   do one section. You read the plan once, then give each builder a brief file with the global
   contract plus its own section. Nothing else goes in the brief.
2. **One question round, then no interruptions.** All product questions come before the first
   build. After the green light, the run continues until nothing more can be built without the user.
3. **Every session starts from a merged, green `main`.** Sessions run one at a time. You wait for
   each PR to merge and check `main` before you dispatch the next session.
4. **Human steps never stall the run.** A session blocked on the user is set aside. Every session
   that doesn't depend on it still gets built. The user gets one list at the end.
5. **A usage limit doesn't lose the run.** A checkpoint file records the state of every session, so
   a new `/orchestrate` on the same plan resumes where the last one stopped.

---

## Phase 0 — Locate the plan, look for a run in progress

1. **Locate the plan.** Use `$ARGUMENTS` (slug or path). Plans live in `~/.claude/plans/`. Two
   layouts are supported:
   - **Single file with S-sections.** A session index table, a global contract, then `## S1 — …`,
     `## S2 — …` sections. Example: `audit-2026-12-build.md`.
   - **Overview plus per-build files.** An overview with a shared contract and a build sequence table
     naming one plan file per build. Example: `sophie-games-00-overview.md` with
     `sophie-games-1-bingo.md` and the rest.
   - **A plain single-session `/build` plan** is a run of one session. Still valid. Say so in one
     line, then continue.
   Never treat `*.checkpoint.md`, `*.notes.md`, `*.orchestrate.md` or `*.brief.md` as a plan.
2. **Look for a run checkpoint:** `~/.claude/plans/<slug>.orchestrate.md`. If one exists and is not
   marked `COMPLETE`, **resume from it** (§Resume). Don't re-ask the questions it records as answered.
3. **Check the seat.** State in one line the model and effort you believe this session runs at. If
   you are not Opus, say *"`/orchestrate` needs an Opus high session"* and stop.

---

## Phase 1 — Understand the plan (read it once, in full)

Read the whole plan, and every per-build file it names. This is the only full read in the run.
Build a **session table** in your head, then in the checkpoint:

| Field | Where it comes from |
|---|---|
| id | `S1`, or the build number |
| title | section heading |
| section location | file, plus the line range of the section (for brief extraction) |
| tier and effort | the section's §Execution (`Opus high`, `Opus medium`, `Sonnet`) |
| depends on | the index's Depends column, plus any file the section says another session creates |
| due / gate | the index's Due column, "gated", "only if step 0 says so", "when wanted", a future date |
| human steps | phone checks, D1 Console migrations, manual re-imports, anything marked "needs a human" |
| files | the section's task table (for spotting shared-file conflicts with stale anchors) |

Then check the plan the way a careful builder would, and collect every problem in one list:

- **Gaps a builder can't fill.** A number with no inputs, an unnamed file, a contract owned by no one,
  "the implementer should determine…". A builder will invent a value here.
- **Contradictions between sessions.** One session deletes something a later one uses. Two sessions
  claim the same registry id. A dependency that isn't in the index.
- **Order and dependency problems.** A session that depends on a later one. A due date the order
  can't meet.
- **Sessions that may not be wanted now:** gated ones, "when wanted", due dates far in the future.
- **Product questions the plan leaves open.**
- **Recorded deferrals** (global CLAUDE.md §8a). If a task row or the plan says a session waits for
  something ("after the November trip"), it is out of the run unless the user lifts it.
- **Already done.** For each session, check `git log origin/main` and recent merged PRs
  (`gh pr list --state merged --limit 30`) for its work. A merged session is marked `done`, not
  rebuilt.

Decide technical forks yourself and record them in the checkpoint. Ask the user only about product
questions, scope, and slicing (memory "Product questions only").

---

## Phase 2 — One question round, then the green light

Show the user, in chat, short:

1. **The run.** One table: id, title, tier, depends on, status (`to build` / `already merged` /
   `deferred` / `gated` / `needs your answer`).
2. **Cost.** Number of builder sessions and their tiers. Each builder typically runs 150–400k tokens
   including its own workers. Name the total roughly, once.
3. **Human steps you can already see**, per session. These run after the session's merge and don't
   block the run (§Blocked sessions).

Then ask every open question in **one** `AskUserQuestion` call (up to four questions; a second call
only if there are more). Always include, unless the plan settles it:

- which gated, "when wanted" or far-future sessions are in this run;
- every product question from Phase 1.

**Wait for an explicit green light.** If the invoking message already answers everything (for example
`/orchestrate audit-2026-12-build S1-S10, skip S11-S13`), list the run and proceed. Record every
answer in the checkpoint's Decisions section, so a resume and every brief can use them.

After the green light, **don't ask the user anything else until the run ends.** Something that needs
the user marks that session `blocked` (§Blocked sessions). It doesn't stop the run.

---

## Phase 3 — Preflight (once)

- **The checkout.** The run uses the main checkout of the repo, one session at a time. Record the
  current branch. Confirm the tree is clean (`git status --porcelain` empty). If it isn't, stop and tell
  the user: a builder would commit their uncommitted files.
- **Another writer.** If another session might be building in this checkout, use a `git worktree`
  for the whole run and tell builders its path.
- **The merge path.** Read the repo's CLAUDE.md "Shipping" rule and note which applies:
  - **CI merges** (yearly): the builder opens the PR and stops. You wait for the merge. Never run
    `gh pr merge`.
  - **Builder merges** (the repo's CLAUDE.md authorizes merging once CI is green): the builder merges
    and reports the merge.
  - **Neither**: the run can't continue past session 1 without the user merging. Tell the user now,
    before the green light, and offer to stack sessions instead only if they ask.
- **`npm test` on fresh `origin/main`** (or the repo's test command): `git fetch`, then run it in a
  throwaway worktree, or on a detached `origin/main` if the tree is clean. A red `main` before S1 is a
  stop: tell the user.
- **Write the checkpoint** (§Checkpoint) with every session's state.

---

## Phase 4 — The loop

Repeat until no session is `to build`:

### 4.1 Pick the next session

The lowest-ordered session that is `to build` and whose dependencies are all `done`. A session that
depends on a `blocked` or `failed` one becomes `waiting on S<N>` and is skipped. Sessions run **one at
a time**, never in parallel.

### 4.2 Write its brief file

Write `~/.claude/plans/<slug>.<id>.brief.md`. It is the builder's whole plan. It holds, in order:

1. A header: plan slug, session id, branch name (from the plan's shipping rule), base = fresh
   `origin/main`, the side-notes path `~/.claude/plans/<slug>.notes.md`.
2. **The global contract, verbatim:** locked decisions, shipping rules, generated-artifact policy,
   invariants, common verification. Copy it; don't summarize. Builders bind to exact wording.
3. **The session's own section, verbatim:** Execution, Contract, reference patches, expected numbers,
   Tasks, Verification, Out of scope, Completion checklist.
4. **Orchestrator notes**, only where needed:
   - user answers from Phase 2 that apply to this session;
   - what earlier sessions in this run changed that this one touches: merged PR numbers, renamed
     symbols, accepted workarounds, a contract value that turned out different. One line each;
   - anchors in a shared file that an earlier session may have moved.

Leave out other sessions' sections, the coverage map, and the decision register. If the section refers
to another session's content ("fixture R from S1", "on top of S1's patch"), **copy that referenced
piece into the brief.** Never send the builder off to read the full plan to resolve a reference.

### 4.3 Dispatch the builder

Pick the pinned agent from the session's §Execution:

| Section says | `subagent_type` |
|---|---|
| Opus, high | `opus-high` |
| Opus, medium (or Opus, no effort named) | `opus-medium` if the section names medium, else `opus-high` |
| Sonnet | `sonnet-medium` (`sonnet-high` if the section says high) |

Dispatch with the **builder brief** (§Appendix A). Mark the session `dispatched` in the checkpoint
first. Then wait for the report. Don't poll, and don't read files the builder is editing.

### 4.4 Read the report

The builder reports one of three states:

- **`PR_OPEN` / `MERGED`:** continue to 4.5.
- **`BLOCKED`:** it needs the user (a product question, a manual step before it can continue, a plan
  that its build disproved). Mark `blocked` with the question in the user's own terms. Continue the
  loop.
- **`FAILED`:** it stopped on a technical problem (an escalation trigger from `/build`, a red base, a
  disproved assumption). Decide:
  - If you can settle it from the plan and the code (a technical fork, a stale anchor, a contract
    detail the plan implies), write the answer into the brief's Orchestrator notes and **re-dispatch
    once**, from the branch the builder left, saying what's already committed.
  - If it is a product decision, or the retry also fails, mark `blocked` or `failed` and continue the
    loop.

Read the report for the same things `/build` reads its workers' reports for: flagged workarounds,
off-spec changes, contract drift, a plan claim the build disproved. Record each in the checkpoint's
Carry-forward section. Later briefs need them.

### 4.5 Wait for the merge

- **CI merges:** start one background wait on the PR (Bash, `run_in_background: true`):
  `gh pr checks <n> --watch --fail-fast`, then `gh pr view <n> --json state,mergedAt,mergeCommit`. The
  automerge job runs after the checks, so if the state isn't `MERGED` yet, run a short loop that
  re-checks every 30 s for up to 10 minutes. You'll be notified when it exits. This wait is the one
  exception to "don't wait on CI". The next session needs this merge as its base.
- **CI fails:** re-dispatch the **same** builder type once with a fix brief: the PR number, the branch,
  the failing check's log tail (`gh run view --log-failed`, last ~80 lines), and "fix only this; push to
  the same branch". A second failure marks the session `failed`.
- **The PR is open but not merging** (no failure, no merge after the wait): mark `failed` with the
  reason. Don't merge it yourself.

### 4.6 Light check on `main`

After the merge:

1. `git fetch` and confirm the merge commit is on `origin/main`.
2. Run the repo's test command on fresh `origin/main`. Red means stop the whole run. Later sessions
   would build on a broken base. Report to the user.
3. Compare the builder's completion checklist with its section's checklist. Every item is ticked or
   named in the PR's "Not verified" or "Follow-up" section.
4. Record in the checkpoint: `done`, PR number, merge SHA, the "Not verified" items that need the user
   (phone checks and similar), and the carry-forward notes.

Then loop back to 4.1.

---

## Blocked sessions

A session is `blocked` when only the user can unblock it. It **doesn't** stop the run:

- Sessions that don't depend on it keep building.
- Sessions that do depend on it are marked `waiting on S<N>`.
- Post-merge human checks (a phone check, a look at the device) don't block anything. They go on the
  final list.
- A **pre-merge** manual step (a D1 Console migration the code needs before it can work, a step 0 that
  needs the live DB) blocks that session only.

The run ends when no session is `to build` with its dependencies met. If sessions are still blocked at
that point, the final report asks the user every blocking question at once (Phase 6). After the user
answers, run `/orchestrate <plan>` again. It resumes and builds only what the answers unblocked.

---

## Phase 5 — Final review (after the last session merges)

Skip this if the run built only one session.

Pull `main`, then review the run as a whole, the way no single builder could:

1. **Gates.** The repo's full test command, plus any mutation or guard check the plan names
   (yearly: `npm test`, `npm run test:mutate`, `npm run build && npm run verify`).
2. **Seams across sessions.** For each file two or more sessions touched, read the merged result
   around each session's anchors. Look for one session's change undone or duplicated by another.
   For each shared registry, contract or lockstep list in the plan, grep both directions: dead
   references and orphan entries.
3. **Invariants.** Sweep the merged diff (`git diff <base-sha>..origin/main`) for the plan's named
   prohibitions.
4. **Docs.** The docs each session was told to update reflect the final state, not an intermediate
   one.
5. **The plan's own final-review section**, if it has one. Run it as written.

Small fixes go in **one** review PR, built by an `opus-medium` builder with a brief listing each fix
precisely. Anything larger goes in the side notes with "needs a plan".

---

## Phase 6 — Report

Mark the checkpoint `COMPLETE` (or `STOPPED — <reason>`). Then report to the user:

1. **Run table:** id, title, state, PR link.
2. **Waiting on you**, as one numbered list. Blocking questions first, then pre-merge manual steps,
   then post-merge checks (phone checks with what to look for and the expected result).
3. **What the builds disproved.** Any plan claim a builder found to be wrong, in plain terms.
4. **Side notes:** path, plus the top three by ROI, one line each (`/build` §Side notes).

If sessions are still blocked, ask the blocking questions with `AskUserQuestion` at the end of this
report and record the answers. Then say: *"Run `/orchestrate <plan>` again to build what these
answers unblock."*

---

## Checkpoint

`~/.claude/plans/<slug>.orchestrate.md`, next to the plan, never in the repo. Rewrite it after
Phase 3, on every dispatch, on every report, and on every merge. A fresh session must be able to resume
from this file alone.

```markdown
# Orchestrate — <slug>
plan: <path(s)>   repo: <path>   start branch: <branch>   base: <sha>   updated: <ISO>
merge path: ci | builder | user     side notes: ~/.claude/plans/<slug>.notes.md

## Decisions (from the question round, and technical forks taken)
- <question> → <answer> (user | orchestrator)

## Sessions
| id | title | agent | depends | state | branch | PR | merge sha | notes |
|---|---|---|---|---|---|---|---|---|
| S1 | … | opus-high | — | done | audit/s1-year-freeze | #330 | abc1234 | phone check pending |
| S2 | … | sonnet-medium | — | dispatched | audit/s2-importer | — | — | brief: <slug>.S2.brief.md |
| S12 | … | opus-high | — | deferred | — | — | — | user: not this run |

States: to build · dispatched · pr open · done · blocked · waiting on S<N> · failed · deferred · already merged

## Carry-forward (fed into later briefs)
- S1: <workaround / off-spec / changed contract value>, affects S3, S4

## Waiting on the user
- S1 (post-merge): phone check — <what to look at, expected result>
- S13 (blocking): <question>
```

## Resume

When a checkpoint exists and isn't `COMPLETE`:

1. Tell the user in one line what you're resuming from.
2. For each `dispatched` or `pr open` session, check what's real:
   `git ls-remote origin <branch>`, `gh pr list --head <branch> --state all`. Then:
   - PR merged → run 4.6 and mark `done`;
   - PR open → resume 4.5;
   - branch with commits but no PR → re-dispatch the builder on that branch, saying what's committed;
   - nothing → re-dispatch from the same brief.
3. If the user's resume message answers blocked questions, record the answers, add them to those
   sessions' briefs, and set them back to `to build`.
4. Continue at Phase 4. Skip Phase 2, except for questions the checkpoint doesn't record as answered.

---

## Rules

- Read the plan in full **once**. Builders read only their brief file. Never tell a builder to read
  the full plan.
- One question round before the first build. After the green light, nothing interrupts the user until
  the final report.
- Sessions run one at a time, each from a fresh, green `origin/main` after the previous merge.
- Follow the repo's merge rule exactly. In yearly, never `gh pr merge`, never `--auto`. Waiting for
  CI's merge is the one CI wait this skill allows.
- Builders may launch **Sonnet workers**. Workers may **not** launch subagents. The ban is one level
  deeper than in `/build`, not lifted.
- A blocked session never stops the run. A red `main` always does.
- One automatic retry per session (a FAILED report, or a CI failure). The second failure is recorded,
  not chased.
- Decide technical forks yourself and record them. Ask the user only product, scope and slicing
  questions.
- Keep each report you read down to the checkpoint and carry-forward lines. Over 20+ sessions, your
  context is the scarce resource. The checkpoint is the memory, not the transcript.
- Side notes: one file per plan, `~/.claude/plans/<slug>.notes.md`. Builders append to it. Only one
  builder runs at a time, so there is one writer at a time. Workers never write to it.

---

## Appendix A — builder brief

```
You are the /build orchestrator for ONE session of a multi-session plan, run by a grand
orchestrator. Repo: <repo path>. Session: <id> — <title>.

YOUR PLAN is the brief file below. It holds the global contract and your session's section,
verbatim. Do NOT read the full plan file or other sessions' sections. Everything you need is in
the brief. If something seems missing, report BLOCKED or FAILED; don't go looking for it.
  Brief:      ~/.claude/plans/<slug>.<id>.brief.md
  Side notes: ~/.claude/plans/<slug>.notes.md (read first; append what you notice)

HOW TO BUILD
Read ~/.claude/skills/build/SKILL.md and follow it as if the user had run `/build` on the brief
file, with these overrides:
- Phase 0 tier check: you were pinned to the tier the section asks for. Skip the check and the
  downgrade offer.
- You cannot ask the user anything (no AskUserQuestion). Where /build would ask or wait for the
  user, stop and report BLOCKED with the question, or decide a purely technical fork yourself and
  record it in the commit message.
- Cost line: state it in your report, then proceed without waiting.
- Nesting: you MAY launch Sonnet workers with the Agent tool (model: sonnet, or subagent_type
  sonnet-medium), one at a time or in parallel under /build's file-exclusivity rule. Every worker
  brief must carry /build's nesting ban verbatim: workers launch no subagents. If you have no
  Agent tool, do the work yourself and say so in the report.
- Branch: <branch> from a fresh origin/main (`git fetch origin && git switch -c <branch>
  origin/main`). <If resuming: the branch already exists with commits <shas>; continue from it.>
- Shipping: <ci: push, `gh pr create`, and STOP. Never `gh pr merge`, never --auto. CI merges.>
  <builder: merge once CI is green, per the repo's CLAUDE.md.>
- Checks you can't run (a phone, a live database) go in the PR's "Not verified" section. They don't
  block you.
- Your checkpoint: ~/.claude/plans/<slug>.<id>.checkpoint.md (per /build).

REPORT BACK, in this shape and nothing longer (the grand orchestrator keeps only this):
STATE: PR_OPEN | MERGED | BLOCKED | FAILED
PR: <url or —>   BRANCH: <name>   HEAD: <sha>
CHECKLIST: <n>/<m> ticked; unticked: <ids and why>
NOT VERIFIED: <one line per item, with who can check it and the expected result>
CARRY-FORWARD: <workarounds accepted, off-spec changes, contract values that differ from the
  plan, renamed or moved symbols, anything a later session touching the same files must know>
DISPROVED: <any plan claim the build showed to be wrong, with both numbers>
BLOCKED/FAILED: <the question for the user, or the technical reason, and what's already committed>
SIDE NOTES: <count appended>
```

## Appendix B — fix brief (CI failure)

```
Same session, same rules as your original brief (~/.claude/plans/<slug>.<id>.brief.md).
PR <n> on branch <branch> failed CI: <check name>.
Log tail:
<last ~80 lines of `gh run view <run> --log-failed`>
Fix only this failure. Commit with a real message, push to the same branch, don't open a new PR.
Report in the same REPORT BACK shape.
```
