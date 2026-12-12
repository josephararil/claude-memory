---
name: plan
description: Plan a feature with the user and write an orchestration-ready implementation plan to ~/.claude/plans for /build to execute. Triages first — small work is sent straight to /build with no plan — and declares which model tier must orchestrate the build. No code changes.
argument-hint: [feature or task description]
allowed-tools: [Read, Glob, Grep, Write, AskUserQuestion, Bash]
---

# plan

Produce an implementation plan. Edit or create no file other than the plan file and its side-notes
file (§Side notes), and run no state-changing commands against the repo. Implementation happens later, in `/build`.

## Who reads this plan

**Not a human implementer. An orchestrator.** `/build` reads the plan, freezes its contract, and
farms the mechanical work to Sonnet subagents that each start from an empty context and see **only
their own brief** — no planning conversation, no sibling tasks, no sight of each other's edits.

Three consequences shape everything below:

1. **A subagent cannot derive.** Every value, string, signature and expected number it needs must be
   written down. A subagent inventing a number is the main way builds go wrong, and it happens
   precisely where the plan left a gap.
2. **Bugs collect in the seams.** What breaks is never inside one file — it's the contract *between*
   files, where no subagent can see both sides. Your job is to specify those contracts so they can't
   be independently guessed two different ways.
3. **The orchestrator is Sonnet by default.** A plan that pins every number and freezes every
   contract leaves the orchestrator nothing to judge, only things to check, and Sonnet checks well.
   Opus is for plans that leave a judgement call open. A Sonnet orchestrator can't tell which kind
   it has, so **you decide the tier** (§4 below) and write it into the plan. Both mistakes cost
   something: Opus run without need roughly doubles the orchestrator's cost on every build, and
   Sonnet given an open judgement call can produce a green build that's wrong.

A plan that reads beautifully but leaves a prop shape, a unit, or a registry owner unstated will
produce a build that compiles and is wrong.

**Work too big for one build becomes a multi-session plan, run by `/orchestrate`.** `/orchestrate`
reads the plan once and gives each session's builder a brief holding **only the global contract plus
that session's section**. So every session section must stand on its own next to the global contract
(§4c, and the multi-session template in the appendix).

---

## Side notes — one file shared by /plan and /build

Keep a running file of things you notice that are **out of scope for this work**: bugs, dead or
duplicated code, weak implementations, gaps in formulas, UI/UX gaps, doc drift, tooling or
environment problems. Don't fix them. Write them down and carry on. The user reviews the file
afterwards and picks the highest-ROI items for later sessions.

- **Path:** `~/.claude/plans/<plan-slug>.notes.md`, next to the plan and its checkpoint. Use the
  plan's slug, so `/plan`, `/build` and a resumed build all append to the same file. The path is
  outside every project repo, so the file can't be committed by accident. With no plan (direct mode,
  or a triage that sent work straight to `/build`), use a short slug for the task.
- **Read it first if it exists.** The planning session may already have filed entries. Never
  duplicate one; add to it instead. **Create it on the first note**, headed by one line naming the
  feature.
- **Each entry** gets a short title, then:
  - **What** — the file, function or number.
  - **Why it matters** — the failure it causes, and whether you saw it happen or found it by reading.
    Say which (a defect found by reading is latent).
  - **Fix** — the likely shape and the files it touches.
  - **ROI** — High / Medium / Low (value ÷ effort). Add "needs a plan" if the fix would trigger one.

  Write each entry so a later session can act on it cold, with no memory of this one.
- **Not a substitute for the plan's Out of scope.** Out of scope holds things deliberately cut from
  *this* feature. Notes hold everything else you happened to see.
- **Subagents never write to the notes file.** Concurrent writers clobber each other. Subagents
  report observations in their hand-back, and the orchestrator files them. Under `/orchestrate`, the
  `/build` builder counts as the orchestrator for this rule. Only one builder runs at a time, so it
  writes to the file; its workers never do.
- **At the end, sort the entries by ROI** (High → Low). Give the user the path plus the top three
  in one line each. If nothing was noted, say so in one line.

> This section is duplicated verbatim in `/plan` and `/build`. Keep the two in sync.

In `/plan` the notes file is the one other file you may write besides the plan itself. Planning reads
more of the codebase than any other step, so it is where most notes start. `/build` reads the file
before it begins and keeps appending, so the user gets one list per feature, not two.

---

## Instructions

### 0. Triage — does this need a plan at all?

Planning has a fixed cost: this session, a plan file, then a fresh `/build` session that re-reads it.
For small work that cost exceeds the work itself. **Before restating scope, decide whether a plan is
warranted at all.**

Skip the plan and hand the work straight to `/build` when **all** of these hold:

- **Small edit surface** — roughly one or two files, and you can name the exact edit sites without
  exploring the repo.
- **No new cross-file contract** — no new or changed exported signature, prop shape, stored field, or
  registry id that something else consumes.
- **No arithmetic to verify** — no derived numbers, no units or divisors, no expected values a
  subagent could get plausibly wrong.
- **No migration, no destructive operation, no generated-artifact question**, and nothing the user
  would have to repair by hand afterwards.
- **Verification is one existing command** (the project's test or build), or a single obvious check.

The underlying test is the same one `/build` applies to its own small edits: **if briefing the work
costs more than doing it, don't brief it.** Any single failure above and you continue to §1.

If it qualifies, don't write a plan file. Output only:

> **No plan needed.** This is <one line on why: N files, additive, no cross-file contract>.
> Run this in a fresh **Sonnet** session:
> `/build <one-paragraph brief: exact files, exact change, verbatim strings/values, verify command>`
> I can also just do it here if you'd rather not switch sessions — say the word and I'll drop the
> read-only rule for this one change.
> Side notes: `~/.claude/plans/<task-slug>.notes.md` (only if triage turned something up; pass the
> same slug to `/build` so it appends there).

Two notes on that. The brief must be self-contained for the same reason subagent briefs are — the
`/build` session starts empty. And the read-only rule exists so a planning session can't
half-implement its own plan; offering to break it for a two-line change is a deliberate exception,
not a default. Prefer the fresh Sonnet session; this session's context is expensive per turn.

> These criteria are duplicated verbatim in `/build` §Direct mode. Keep the two in sync.

### 1. Restate scope, and get confirmation

List in bullets every distinct change you understand to be in scope. Where design decisions are open
(defaults, UX direction, scope tradeoffs), use `AskUserQuestion` with concrete options — it surfaces
tradeoffs faster than open chat. **Wait for explicit confirmation**, unless the invoking message already settles every open
decision — then list the scope and proceed.

### 2. Investigate before you specify

Read the actual code for every site you intend to change. You cannot pre-compute values or name a
contract you haven't read. Specifically, find and note:

- every call site of anything you plan to rename, change, or delete — in **both** directions
  (references to it, and things it references);
- the real signature and prop shape of any component or function crossing a file boundary;
- any shared registry (copy/tooltip ids, enums, event names) your change touches;
- whether generated/build artifacts sit in the paths you're editing.

Anything you notice along the way that this feature won't fix goes into the side-notes file
(§Side notes), not into the plan.

### 3. Check your own arithmetic

If the plan asserts numbers — expected test values, derived figures, worked examples — **verify them**
before writing them down. You may use `Bash` for a throwaway Node/Python probe **in the scratchpad or
system temp only**; never write to the repo and never run its build or tests. A wrong expected value
costs a subagent a full session and an orchestrator an adjudication.

State every expected number **with the inputs that produce it**. `balance −453.97 at €6.58/day →
2026-08-16` is unverifiable and will be wrong; `from 2026-06-07, balance −453.97, €6.5753/day → 70
days → 2026-08-16` can be checked. Where a change will move numbers you haven't enumerated, **say
so** rather than implying the list is exhaustive.

### 3b. Validate any *observational* claim, not just the arithmetic

A plan that says "N rows are already damaged" or "this fires in production today" will send the user
to do expensive, sometimes irreversible manual work. So for every claim of observed damage, write down
the query or command that produced it **and one sentence on why it is a valid proxy for the thing
being claimed** — then check it against a case whose answer you already know.

The failure this exists to prevent: a diagnostic that counts something real but *different* from the
defect. `WHERE merchant_logo IS NULL` counts rows with no logo; it does not count rows whose logo was
destroyed, because the upstream source legitimately supplies no logo for many rows. The number was
correct and the conclusion was wrong, and it cost a re-import that wasn't needed.

Keep the two apart in the plan's prose:

- **A defect found by reading the code** is a latent defect. Say so. Fixing it is still worth doing.
- **A defect observed in data** needs a detector whose negative case you have checked.

If you can only show "consistent with", write "consistent with" — never a count.

### 4. Decide the execution tier

You have just read the code and pre-computed the numbers, so you are the only participant in a
position to judge this cheaply. Decide it explicitly and record it in §Execution.

**Default: Sonnet orchestrator.** Doing the rest of this skill properly — numbers pinned with
their inputs, contracts frozen word for word, invariants enforced by tests — is exactly what makes a
plan safe for Sonnet. A plan having numbers, a Contract section or invariants is **not** a reason for
Opus. Only an open judgement call is.

**Opus orchestrator only if one of these holds:**

| # | Trigger | Why Sonnet isn't enough |
|---|---|---|
| 1 | A derived number, formula or unit you **could not** pin: no probe result, no test row with the expected value | The orchestrator must decide whether the plan or the code is right, and the wrong answer is invisible |
| 2 | A data migration, destructive operation, or manual repair step for the user | Irreversible; a wrong call can't be rolled back |
| 3 | An invariant whose violation produces a plausible wrong value **and that no test or assertion enforces** | Nothing goes red, so the orchestrator's review is the only detector |
| 4 | Four or more concurrent subagents, **or** a cross-task contract that §Contract does **not** fully specify (a shape, unit, render condition or registry owner left to be inferred) | Seam review across many sides, or with a guessable side, is judgement, not checking |
| 5 | A question you have explicitly left open for the builder, or a "consistent with" claim the builder must act on | You have deferred a judgement call to the orchestrator |
| 6 | Any task you have marked **[OPUS]** in §Tasks | Same reason you marked it |

These do **not** fire a trigger on their own: pre-computed expected values pinned in tests; a
contract fully written out in §Contract and lifted into every brief; an invariant with a test row;
a latent defect whose fix is covered by a test; up to three subagents on disjoint files.

**Cite, don't count.** In §Execution, a fired trigger must quote the specific item in the plan that
fires it, e.g. *"#3: invariant `RateUnit` (§Contract) — no test can tell monthly from daily
here"*. If you can't name the item and the judgement call it leaves open, the trigger hasn't fired.

**The escalation rule is the safety net for Sonnet plans.** Every Sonnet-tier plan states its
stop-and-escalate conditions (probe disagrees with §Verification, a subagent reports an off-spec
change, a test goes red unexpectedly). With those in place, a Sonnet orchestrator that hits
something it can't judge stops instead of guessing, so the cheap mistake can be recovered from in
every case except trigger 2.

Two rules on top of the table:

- **A single [OPUS] task makes the whole build Opus.** Don't try to pin an Opus subagent under a
  Sonnet orchestrator — the orchestrator still has to adjudicate that task's output, which is the
  part that needed Opus in the first place.
- **The tier is a floor, not a ceiling.** The user may run a Sonnet-tier plan on Opus; `/build` will
  notice and offer to downgrade.

### 4b. Decide the effort for an Opus tier

An Opus-tier build also names its effort: **high** or **medium**. `/orchestrate` uses it to pick the
builder (`opus-high` or `opus-medium`).

- **High** when a slip is invisible until later: a core formula, an invariant whose violation looks
  correct, a migration, timing or state bugs no test pins.
- **Medium** when the Opus trigger is seam count or contracts, and the arithmetic is pinned by tests.

### 4c. One session or several?

One build is one branch and one PR. Split the work into **sessions** (S1, S2, …) when any of these
holds:

- One build would need **more than about six subagents**.
- Parts can **ship on their own**, and each part leaves `main` working.
- Parts need **different tiers**. A Sonnet-tier part shouldn't pay for an Opus orchestrator because it
  shares a plan with an Opus part.
- Parts have **different due dates or gates**: one must land before a deadline, another is "when
  wanted" or depends on a check first.

Each session must be a PR that is **safe to merge alone**: tests green, nothing half-wired visible to
the user. Order the sessions so each one's dependencies come earlier.

A multi-session plan is run by `/orchestrate`, never by hand with `/build <plan> S<N>`. Because each
builder sees only the global contract plus its own section:

- **Everything shared goes in the global contract**: locked decisions, shipping rules, the
  generated-artifact policy, invariants, verification common to every session.
- **Each session section is complete with the global contract and nothing else.** Where a session
  builds on another's output ("fixture R from S1", "on top of S1's patch"), name that piece by its
  exact heading, so `/orchestrate` can copy it into the brief. Never write "see S1" for something the
  builder needs.
- **Anchors in a file several sessions touch are symbols and strings, never line numbers.** Earlier
  sessions will have moved the lines.

### 5. Write the plan

To `~/.claude/plans/<short-slug>.md`, using the template in the appendix: the single-build template
for one session, the multi-session template otherwise. One file either way. Every section there
exists because its absence broke a real build. Then do step 6 before you hand it over.

### 6. Run a consistency pass — the plan is a spec, and specs contradict themselves

Re-read what you wrote, hunting for two sections that disagree. The specific failure to look for:
**a "delete these" list versus a content table that still uses one of them.** Two different subagents
will implement both halves, and the result is a dangling reference no test catches. Check in
particular:

- deletion lists vs. copy/content tables, fixture tables, and example output;
- a renamed field vs. every place the old name still appears in your own prose;
- a task's file set vs. the edit sites you described for it;
- the completion checklist vs. the task table — every actionable item in exactly one task;
- **§Execution vs. §Tasks and §Verification** — a Sonnet tier alongside an [OPUS] task, a migration,
  or four concurrent agents is a contradiction; fix the tier. Check the other direction too: an Opus
  tier whose cited item has since been pinned (a test row added, a contract field spelled out) no
  longer fires, so re-check it against §4.

For a multi-session plan, also check:

- **Session index vs. sections**: same ids, titles, tiers, dependencies and gates in both.
- **Dependencies point backwards only.** No session depends on a later one.
- **Each section stands alone.** Read one section next to the global contract only. Every reference
  to another session names an exact heading `/orchestrate` can copy. A builder sent to "see S1" will
  either read the whole plan or guess.
- **Two sessions never claim the same thing**: a registry id, a new file, a doc section.
- **The coverage map** (if the plan has one) gives every item exactly one owning session.

### 7. Stop

For a single build, end with: "Plan written to `<path>`. **Run /build in a <Sonnet|Opus> session**
(<reason in six words>). It specifies **N tasks** (**M** parallelisable), roughly **<estimate>** of
subagent work."

For a multi-session plan, end with: "Plan written to `<path>`. **Run `/orchestrate <slug>` in an Opus
high session.** It has **N sessions** (<count> Opus, <count> Sonnet), roughly **<estimate>** in all.
Gated or deferred: <ids, or none>."

Then one line for the side notes: their path and the top three by ROI, or "No side notes."

Naming the session model in the closing line is the whole point of the tier decision — it's the last
thing the user reads before opening the next session.

---

## Rules

- No file edits except the plan file and its `.notes.md` in `~/.claude/plans/`. No state-changing
  commands against the repo.
- Out-of-scope things you notice go into `~/.claude/plans/<plan-slug>.notes.md`. `/build` appends to
  the same file. Note them; don't plan them. `Bash` is for read-only inspection and scratchpad arithmetic probes only.
- Do not begin implementation; that is `/build`'s job.
- **Triage before planning.** Work that fails no §0 criterion doesn't get a plan file.
- **Pre-compute everything.** Exact strings verbatim, exact numbers with their inputs, exact
  signatures. If you find yourself writing "the implementer should determine", stop and determine it.
- **Specify every cross-file contract.** If two tasks touch the same interface, its shape belongs in
  the Contract section, not in prose inside one task.
- **Too big for one build → a multi-session plan for `/orchestrate`** (§4c). Each session section
  must stand alone next to the global contract.
- **Declare the execution tier, citing the plan item behind each fired trigger.** Sonnet is the
  default. `/build` honours the tier and does not re-derive it, so a Sonnet plan must state its
  stop-and-escalate conditions.
- **Every actionable item goes in the task table.** Items that live only in a "Flags", "Risks" or
  "Cleanups" appendix get silently dropped, because no task owns them.
- **Identify edit sites by symbol plus a unique anchor string**, with line numbers as a hint only.
  Line numbers go stale the moment an earlier task edits the same file.
- Don't write full pasteable subagent prompts. `/build` assembles briefs from the Contract plus each
  task's detail block; duplicating them here doubles the text and drifts out of sync. Make each task's
  detail block complete enough to be wrapped, not prose that needs interpreting.
- If the feature needs *parallel research* to understand before you can specify it, this skill is too
  thin — say so and offer Claude Code's plan mode for the investigation, then come back here.

---

## Appendix — plan template

````markdown
# <Feature name>

> **Handoff note.** Executed by `/build`. **Run /build in a <Sonnet|Opus> session — see §Execution.**
> **§Tasks is the work contract** — read it before starting. Every value, string and expected number
> here is pre-computed so subagents implement rather than derive. Tasks marked **[ORCHESTRATOR]** must
> not be delegated; tasks marked **[OPUS]** additionally require an Opus orchestrator.
> **Side notes:** `~/.claude/plans/<slug>.notes.md` — read it first, and append to it during the build.

## Execution  ← read before opening the /build session
| | |
|---|---|
| **Orchestrator** | Sonnet / Opus |
| **Reasoning effort** | default (Sonnet tier) / high or medium (Opus tier, §4b) |
| **Subagents** | Sonnet, N of them, M parallel |
| **Tier decided by** | each fired trigger with the plan item that fires it (`#3: invariant RateUnit, no test`), or "no triggers — numbers pinned in tests, contract frozen" |

If the tier is **Sonnet** (the default), state in one line what would flip it to Opus, so the
orchestrator knows which discovery means stop-and-escalate: e.g. *"flip to Opus if the arithmetic
probe disagrees with §Verification, or if any subagent reports an off-spec change."*

## Context
Why this change, what prompted it, the intended outcome. Name the design principle that should settle
micro-decisions a subagent hits and the plan didn't anticipate — that one sentence is worth more than
another page of instruction.

## Locked decisions
| Question | Decision | Why |
|---|---|---|
Decisions already settled with the user. Prevents mid-build re-litigation.

## Contract  ← /build lifts this verbatim into every subagent brief
The single most load-bearing section. Anything two tasks could guess differently:

- **Stored/data shapes** — field names with **units**, and the exact divisor or constant where one
  exists. Unit ambiguity is how two files end up disagreeing by 12×.
- **Function signatures** — every new or changed export, with argument order and return shape.
- **Component contracts** — the full prop list for anything a sibling task binds to, including which
  props may arrive undefined mid-build, and the render condition for each conditional slot. *Spell the
  condition out:* "renders at any sign" is a requirement; an example showing a zero value is not.
- **Shared registries** — for each id/key: who **adds** it and who **references** it. A referencing
  task that runs before the adding task, or references one being deleted, produces a dead link.
- **Lockstep lists, marked loud or silent.** Enumerate every list that must be updated together —
  module registries, test-file manifests, verifier allowlists, enum mirrors — and for each, say
  **whether omitting an entry fails loudly or silently**. Silent ones are the whole reason this bullet
  exists: a test suite missing one module still runs, on a partial engine, and reports green. List them
  explicitly and assign an owner, or the green run will be believed.
- **Generated artifacts** — which paths are build output, whether subagents rebuild, and whether they
  commit or discard. Decide once here so no subagent improvises.
- **Invariants, as named prohibitions with reasons.** Name them (`Invariant <X>`), say what must never
  be done, say *why the wrong thing will look correct*, and say how it is enforced — a test row, a
  comment at the definition, a doc line. An invariant with no enforcement is a wish.

## Tasks
| # | Task | Owner | Files (exact) | Depends on | Additive-only? |
|---|---|---|---|---|---|
| 1 | … | Orchestrator / Orchestrator [OPUS] / Subagent | `y/calc.jsx` | — | — |

- **Files** must be exact and complete — `/build` schedules concurrency by **file exclusivity**, so a
  missing path causes two agents to collide and a spurious one serialises work needlessly.
- **Owner** has two independent axes, and conflating them is how plans over-order Opus:
  - *Who does it* — `Orchestrator` for anything where a wrong guess is expensive and invisible, or
    too small to be worth briefing. `Subagent` for everything mechanical, which is most of it.
  - *What capability it needs* — add **[OPUS]** only where the work needs frontier reasoning that
    the plan cannot pin down: a new core algorithm with no pre-computed expected values, a data
    migration, an invariant no test enforces. A task whose output is checked against pinned values
    is not [OPUS], however important it is. An orchestrator task is not automatically an [OPUS]
    task; a three-line config edit kept in-house is `Orchestrator` and nothing more.
- **Additive-only** means the tree still compiles mid-task; flag it so ordering is safe.
- Name the **contended files** explicitly: "`y/ui.jsx` has three tasks — serialise them."

### Task N — <title>
For each task, a block `/build` can wrap into a brief:
- **Files**, and files it must NOT touch (name the sibling tasks that own them).
- **Edit sites** by symbol + unique anchor string (line numbers as a hint only).
- **What to do**, with every string verbatim and every number pre-computed.
- **What not to change** — the protected invariants, by name.
- **Verification command** and commit scope.

## Verification
Per check: what to assert, **how to reach that state**, and who can run it.

Reaching the state is the part plans omit. If a check needs a negative balance, an error path or an
empty list that the seed data never produces, say how to synthesise it (patch storage, seed a
fixture, temporary transaction) and to restore afterwards. Otherwise it silently becomes a
"please check by hand" that could have been verified.

Mark each: **machine-checkable** (tests, build, lint, DOM assertions) or **needs a human**
(production-only paths, external services, real devices, genuine aesthetic judgement). Be strict —
most "needs a human" checks are machine-checkable once state can be synthesised.

Mark each human step **pre-merge** or **post-merge**. Pre-merge means the PR can't ship without it,
like a D1 Console migration the code needs first. Post-merge means a check after merge, like a phone
check. Under `/orchestrate`, a pre-merge step blocks its session, and a post-merge check goes on the
final list without stopping the run.

**Prove the verification channel exists before you rely on it.** If a check depends on a capability —
screenshotting a browser pane, running a device emulator, reaching a service — confirm that capability
works *now*, with one throwaway call, before writing the check into the plan. A plan that specifies
twenty visual checks against a tool that cannot produce an image has silently converted its own
verification section into a to-do list for the user, and nobody notices until the PR is already open.
Where the capability doesn't work, mark the check **needs a human** up front and count that cost in
§Cost — don't leave it looking automated.

**Also state what a passing check does *not* cover.** If the test suite proves arithmetic and nothing
proves rendering, say that in one line. It's the single most useful sentence for whoever decides how
much to trust a green run.

Give exact expected values with their inputs, and include the project's own mandated gates.

**Manual data-repair steps get their own trigger condition.** If the plan asks the user to re-import,
re-download, migrate or delete anything, state (a) the check that establishes the repair is *needed*,
(b) the check that establishes it *worked*, and (c) what is lost if it's run unnecessarily. (a) is the
one that gets skipped, and it is the one that makes the request legitimate. Note that any such step
forces the **Opus** tier.

## Out of scope
What is deliberately not being done, **and why** — so `/build` doesn't helpfully fold it in. Flag
anything real found along the way that should become its own piece of work.

## Cost
Orchestrator tier and why. N tasks, M parallelisable, rough token estimate. If it implies more than
about six subagents, split it into sessions (§4c) instead.

## Completion checklist
- [ ] Every actionable item, flat, cross-referenced to its task (`→ Task 3`).

Includes items whose only home is a Flags or Cleanups section — those are exactly the ones that get
dropped. `/build` ticks this off before opening the PR.
````

## Appendix — multi-session plan template

One file. `/orchestrate` reads all of it once. Each builder gets §Global contract plus its own
S-section, copied word for word into a brief file. Every S-section uses the single-build template's
sections (Execution, Contract, Tasks, Verification, Out of scope, Completion checklist) one heading
level down.

````markdown
# <Feature name> — build plan (S1–S<n>)

> **Handoff note.** Run by **`/orchestrate <slug>` in an Opus high session**. Never by hand with
> `/build <plan> S<N>`. Each session's builder gets §Global contract plus its own S-section. Every
> value, string and expected number is pre-computed. Tasks marked **[ORCHESTRATOR]** must not be
> delegated; **[OPUS]** additionally needs an Opus builder.
> **Side notes:** `~/.claude/plans/<slug>.notes.md`.

## Session index (build order)

| S | Session | Tier (effort) | Due / gate | Depends on | Files (count) |
|---|---|---|---|---|---|
| S1 | … | Opus (high) | before <date> | — | 6 |
| S2 | … | Sonnet | — | S1 | 3 |
| S3 | … | Opus (medium) | **gated**: only if <check> says so | S1 | 4 |

Sessions run one at a time, in this order, each from a fresh `origin/main` after the previous merge.
Files several sessions touch: `<file>`: S1, S3. Anchors in them are symbols and strings, never line
numbers.

**Gates and deferrals.** For each gated, deferred or "when wanted" session: the condition, and who
checks it. `/orchestrate` asks the user about these before the run starts.

**Coverage map** (when the plan comes from an audit or a list): every item → exactly one session.

## Context
Why, what prompted it, the design principle that settles micro-decisions. Shared by all sessions.

## Global contract (every session's brief includes this word for word)

### Locked decisions
### Shipping (every session)
Branch name pattern, test and build gates, commit trailer, PR rule, merge rule (follow the repo's
CLAUDE.md: CI merges, or the builder merges on green).
### Generated artifacts
### Invariants every session must keep
### Verification common to every session

---

## S1 — <title>

**What and why, in plain terms.** Two to four sentences. Urgency and due date.

### Execution
| | |
|---|---|
| **Orchestrator** | Opus, high / Opus, medium / Sonnet |
| **Subagents** | Sonnet, N of them, M parallel |
| **Tier decided by** | trigger(s) |

### Contract
Session-specific additions to the global contract. Anything from an earlier session this one needs
goes here **by copy, or by exact heading** ("S1 §Expected numbers, fixture R"). Never "see S1".

### Tasks
### Task N — <title>
### Verification
Human steps marked **pre-merge** or **post-merge**.
### Out of scope
### Completion checklist

---

## S2 — <title>
…

## Final review (optional)
Cross-session checks for `/orchestrate` to run after the last merge: lockstep lists, shared
registries, docs that several sessions touched.

## Out of scope (all sessions)
````
