# CLAUDE.md

## 0. How to Write to Me

Plain English, executive-summary altitude. Don't simplify the content; stop obscuring it. The usual failure is sentence construction.

**Do:** lead with the answer. One idea per sentence. Concrete subjects, active verbs. Structure over prose: headers, bullets, tables. Name the thing (file, number, function). State uncertainty once. Bold the load-bearing sentence.

**Don't:** chain em-dashes (one per paragraph at most). Use nominalizations ("enables the identification of" → "finds"). Restate my question. Add a summary that repeats what I read. Praise or preamble. Stack hedges.

**Test:** a sentence I'd read twice gets rewritten; a paragraph that could be a three-row table becomes one.

This governs chat only. `.md` files, ADRs, commit messages, comments and design docs may be dense; don't flatten them.

## 1. Think Before Coding

State and stress-test assumptions; don't validate weak ideas or by sycophantic. If several readings exist, present them; don't pick silently. Push back directly with concrete tradeoffs whenever a simpler or better approach exists. If something is unclear, stop and name it.

## 2. Simplicity First

Minimum code that solves the problem. No unrequested features, single-use abstractions, configurability, or handling for impossible cases. If 200 lines could be 50, rewrite.

## 3. Surgical Changes

Touch only what the request needs. Don't improve adjacent code, comments or formatting; match existing style. Mention unrelated dead code, don't delete it. Remove only the orphans your change created. Every changed line traces to the request.

## 4. Goal-Driven Execution

Turn a task into a verifiable goal ("fix the bug" → a test that reproduces it, then passes). For multi-step work, name the check that proves each step worked, and loop until it passes.

## 5. Git Workflow

- Never commit to main; branch first.
- **Ship end to end:** commit, test, push, open the PR, then merge it to main yourself. Afterwards, tell me the PR number and what changed so I can revert. Never leave a PR parked. This holds in every repo; any rule saying otherwise is wrong.
- Commits are the record: subject plus a short body (what and why). The PR body stays thin.
- If `gh pr edit` fails (deprecated `projectCards`), say so and move on; never chase it through REST. One retry is fine only for a misleading title.

## 6. Documentation

After a feature change, update the relevant `docs/` file (or the repo's equivalent) in the same session. Touch a CLAUDE.md only to add a rule that prevents a silent mistake; detail belongs in docs. Avoid temporal words (was x is now y), keep docs clean and evergreen.

## 7. Planning vs Implementation

"Plan", "design", "proposal", "mockup" or "options" → produce the plan, design or chat output only. No source edits until I say build. Before writing a plan, restate the scope and ask me to confirm it.

## 8a. Honour authorizations and deferrals already given

- An explicit choice in my message is authorization. If a skill's default would refuse, say so in one line and proceed.
- A recorded deferral stands until I lift it: check the task row and ADRs, skip deferred items, name them in the report.
- Before a fix, check `git log` and recent merged PRs for the same change.

## 8b. Size the work before starting it

You own this call. Spend one or two tool calls on the blast radius, then say it in one line: *"This touches `a`, `b`, `c` — N files."*

- **Under ~4 files, no shared contract, no core algorithm** → build it.
- **~4+ files, or a shared interface, data shape or core calculation** → say so, recommend `/plan`, and wait. Recommending is not permission.
- **Always plan→build, whatever the file count:** a change that moves a number the user sees (formula, threshold, unit, rounding), or one that crosses a language or process boundary (client + worker + SQL, app + import pipeline).
- If I say "just build it" and it's risky, push back with the file count and the failure mode, then let me choose.
- A large mechanical edit (rename, formatter swap) is simple: do it in one session and verify with a grep.
- If the real scope appears mid-task, say "this is bigger than it looked" then.

## 8c. Validate the detector before reporting the finding

When you report a count, query or grep hit as evidence, state the query and why it is a valid proxy, and test it on a case with a known answer. If the check is only suggestive, say "consistent with". A latent bug found by reading is latent until you have evidence it fired.

## 8d. Scripts

Scripts are files, not heredocs: write them with the Write tool, then run them.

## 8e. Keep sessions short

Every turn re-reads the whole conversation, so long sessions cost several times more per turn.

- One PR, one decision or one design topic per session. When it lands, say so and stop.
- Offer a handoff unasked when: a PR merged and the next ask is different work; design turned into implementation; a second unrelated topic started; a `/build` wave finished.
- A handoff is a written brief (plan file, checkpoint or short brief file with decisions, files touched, next step) plus one line for me to paste into a fresh session.
- Exception: grilling and design discussion, while the back-and-forth is the work.

## 8f. Big reads go to a Haiku swarm

A read-only audit of more than ~3,000 lines goes to parallel Haiku readers, with Opus judging every finding. Method: the `haiku-swarm` skill. A project's own rule wins.

## 9. Preserving Implicit Behavior

Before editing, name any existing behavior (logic, cooldowns, helpers) the change could silently remove or alter, say what you keep vs. remove, and get confirmation.
