---
name: haiku-swarm
description: Run a large read-only audit (architecture review, docs-vs-code check, auditing many files, summarising a huge file) through parallel Haiku reader agents, with Opus judging every finding. Use when the job's result is a report rather than a code change and you would otherwise read more than ~3,000 lines yourself, or when a single file is too big to read (big README, SQL dump, log).
---

# Haiku swarm for big reads

Many small Haiku readers find more than one reader or Opus alone on a big read-only audit, at lower
cost. Use them instead of reading the material yourself. **Opus judges:** the readers report, the
main session decides what is true.

## When

- A read-only job whose result is a report, not a code change: an architecture review, checking docs
  against code, auditing many files.
- You would otherwise read more than about 3,000 lines yourself.
- A single file too big to read whole (a 90 KB README, a SQL dump): readers summarise or extract from
  assigned line ranges.
- Not for small reads: a spawn costs about 15–30k tokens before any work, so a file under ~400 lines
  is cheaper to read directly.

## How

1. List the material and count its lines (`wc -l`).
2. One Haiku helper per ~400 lines of material being checked, not counting the code it is checked
   against. At most 16, in path order. Fix the count before spawning.
3. Dispatch all helpers in one message (`model: haiku`, or a pinned haiku agent type).
4. Each helper's brief gives:
   - its exact files or line ranges;
   - what to check;
   - the exact return format: `file`, `line`, `claim`, `evidence` (a quoted line);
   - "report only, change nothing" and "launch no subagents".

## Merge

- Check each finding against the source (grep or a targeted read) before keeping it. Drop what you
  can't confirm. More helpers find more, but they also make more false claims.
- Report the confirmed findings; say how many were dropped.

## Limits

- **Over ~24k lines:** stop and narrow the scope with the user first. That size is untested.
- **A project's own rule wins** (nostos: ADR-077).

## Evidence

claude-model-router v3/v5 results: on an 85-page docs check, 16 Haiku helpers found 86 real errors per
run, against 37–40 for Opus alone, at ~40% of the cost.
