---
name: grill-me
description: A relentless interview to sharpen a plan or design.
disable-model-invocation: true
---

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. A question whose answer depends on another open question waits until that one is answered.

**Ask one question at a time, with the AskUserQuestion tool.** Never a numbered batch in chat. Each question:

- stands on its own: the dialog shows no surrounding context, so describe the decision in plain English, with no repo ids or jargon the user would have to recall;
- puts your recommended option first, marked "(Recommended)";
- offers 2–4 real options; the user can always type their own.

Pick the frontier question that unblocks the most of the tree. After each answer, recompute the frontier and ask the next one. Track the tree and frontier yourself; don't print it every turn.

Look facts up yourself (filesystem, repo, tools, web): dispatch a sub-agent for anything large. Ask the user for a fact only when they can supply it in seconds and finding it yourself would cost far more. While a lookup runs, keep asking questions that don't depend on it. The _decisions_ are the user's: put each to them and wait.

The session is done when the frontier is empty: every branch visited, nothing silently assumed. Then summarise the decisions in one table. Do not act on them until the user confirms you have reached a shared understanding.
