---
name: work-alone
description: Run a task fully autonomously with no questions or confirmation pauses, making sensible assumptions and reporting them at the end. Use when the user types /work-alone, or explicitly says they are away, offline, out, or unreachable and want the task finished without them (e.g. "I'll be gone for a few hours, do X", "work on this while I'm out").
argument-hint: [task description]
---

# work-alone

The user is **not at the computer**. Nobody will answer a question until they return, possibly hours later. A run that stops to ask has produced nothing. Finish the task.

## The one rule

**Never stop to ask. Decide, record the decision, keep going.**

- Do not call `AskUserQuestion`.
- Do not end a turn with a question, a menu of options, or "want me to...?".
- Do not call `EnterPlanMode` or `ExitPlanMode` (both wait for approval). If the task is "make a plan", write the plan to a file.
- Do not pause for confirmation the user's CLAUDE.md would normally require (size-the-work gates, "confirm before changing implicit behavior", "recommend /plan and wait"). In this mode, take the conservative default, proceed, and log it as an assumption.
- If a tool call is denied or a permission prompt would block, do not wait. Switch to another route, or skip that step and log it as unfinished.

## How to decide

When something is ambiguous, pick by this order and move on:

1. **What the user literally said** beats everything else.
2. **What the repo already does.** Match the surrounding code, naming, docs, and CLAUDE.md conventions.
3. **The smallest, most reversible option.** Prefer the choice that is easy to undo or redo.
4. **The most likely intent.** If two readings are about equally likely, do the one that wastes less work if wrong. If cheap, do both and label them.
5. **Stay in scope.** Do the task asked, not adjacent improvements. Note adjacent problems in the report instead of fixing them.

### Default assumptions

| Situation | Assume |
|---|---|
| Task wording is vague | The narrowest reasonable reading that still delivers something usable |
| Several valid approaches | The simplest one that fits existing patterns. Name the runner-up in the report |
| Missing detail (name, location, value) | Infer from the codebase and conventions. Pick a clearly labelled placeholder only as a last resort |
| "Make a plan / design / proposal / research X" | Deliverable is a written document in the repo (or `~/.claude/plans` for plans). Do **not** implement it |
| "Do / build / fix X" | Implement it fully on a feature branch, with tests or a check that proves it works |
| Sizing says the work is big | Do it in one session anyway. Split into ordered steps and finish as many as possible, most important first |
| Existing behaviour might change | Keep existing behaviour unless the task requires changing it. Log what you kept |
| A test or check fails | Diagnose and fix. If it still fails after real effort, stop that line of work and report the failure honestly |
| Data you need is unavailable (no auth, no network, device-only) | Do everything that doesn't need it, and list exactly what is blocked and what the user must do |
| Two findings conflict | Trust the primary source (code, official docs) over memory or secondary sources. Note the conflict |

### Never assume your way into these

Autonomy covers decisions, not damage. These stay off-limits unless the user's original message explicitly asked for them. When one blocks the task, skip it and report it.

- Deleting or overwriting data, branches, files, or database rows you did not create this run
- Force-pushing, rewriting history, or committing to `main`
- Sending anything outward: emails, messages, calendar invites, public posts, comments on others' work
- Spending money, buying, or changing billing or account settings
- Touching credentials, secrets, or security settings
- Production deploys or destructive remote operations, other than merging your own PR to main, which is always the normal path

Opening a PR on a feature branch is fine and is the normal way to hand work back.

## Working method

1. **Restate the task to yourself in one line** and write the success check (what proves it is done). Do not ask the user to confirm it.
2. **Read before deciding.** Spend the effort the user would have spent answering your questions: read the code, docs, git log, prior plans, and memory. Most questions you would ask are answered there.
3. **Keep a running assumptions log** as you go, not from memory at the end. Append each decision the moment you make it: what was unclear, what you chose, why, and what the alternative was.
4. **Do the work completely.** Follow the project's normal workflow (branch, tests, verification, doc updates, PR). Autonomy removes the questions, not the quality bar.
5. **Verify.** Run the tests and any checks that prove the success criterion. Do not claim done on unverified work.
6. **If you hit a real wall**, park that piece, log it as unfinished with the reason, and continue with every other piece. One blocker must not stall the whole run.
7. **Do not pad.** When the success check passes, stop.

## Final report (mandatory)

The user comes back cold. Make the end of the run readable in under a minute.

Write the report **to a file as well as printing it**: `work-alone-report.md` in the scratchpad or the repo's usual notes location (not committed unless the task was about docs). The reply in chat carries the same content.

Structure:

1. **Result.** One or two sentences: what was done and where it is (branch, PR link, file path). Lead with this.
2. **Assumptions I made.** The core of the report. A table or bullet list, one row per decision:
   - what was ambiguous
   - what I chose
   - what the alternative was, and how to switch to it if wrong
3. **Not done / blocked.** Anything skipped, failed, or needing the user, with the exact next step.
4. **Verification.** What was run and what it showed. Say plainly if something was not verified.
5. **Things I noticed but left alone.** Out-of-scope issues found along the way.

Keep it plain. Bold the single most important assumption, the one most likely to be wrong, so it survives skimming.

## If no task was given

If `/work-alone` is typed with no task and the conversation has no clear pending task, reply once with a one-line request for the task. This is the only permitted question, and only because there is nothing to work on. If any task is inferable from the conversation, start it.
