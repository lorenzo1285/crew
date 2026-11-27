---
name: intake
description: "Turn a triaged GitHub issue into Spec Kit work: a bug becomes a [tests] task plus a fix task, an enhancement feeds /speckit-specify. Use for 'take #17' or after /triage."
metadata:
  author: lorenzo1285
  tags: [spec-kit, github-issues, intake]
---

# Intake: from a triaged issue to Spec Kit

`/triage` (mattpocock/skills) decides **what to do** with an issue and writes an **agent brief**.
This skill decides **where it goes in Spec Kit**, so it then runs through the normal workflow
(`crew:workflow`: dev / dev-tests / qa, commit gate). Nothing here changes GitHub or
`tasks.md` without the user's OK.

```
GitHub issue ──/triage──▶ ready-for-agent / ready-for-human + agent brief
                               │
                         /crew:intake #N
                 ┌─────────────┴──────────────┐
          bug in an existing feature     enhancement / larger bug
          → 2 tasks in its tasks.md      → /speckit-specify from the brief
            [tests] regression test        → /speckit-plan → /speckit-tasks
            fix (dev, diagnosing-bugs)
                 └─────────────┬──────────────┘
                   /speckit-implement → QA → commit "Fixes #N"
```

## 1. Read the issue and its brief

`gh issue view <N> --comments`. Use the **Agent Brief** comment (`## Agent Brief`) as the
contract; the issue body and discussion are context.

- No brief, or labelled `needs-triage` / `needs-info` → stop: tell the user to run
  `/triage` on it first (`/triage` is user-invoked; you cannot run it).
- `wontfix` → stop; nothing to build.
- `ready-for-human` → continue, but every task it produces is done by the **lead** (rule 2 of the
  workflow), not an agent; the brief says why it can't be delegated.

## 2. Check it is not already covered

- **Already planned or built?** Search `<specs_dir>/*/spec.md` and `tasks.md` for the brief's
  domain concepts (not only its wording). If a task already covers it, say which and stop.
- **Rejected before?** Read `.out-of-scope/*.md` if it exists; surface a match and ask.

## 3. Choose the route — propose it, the user decides

| Route | When | Example |
|---|---|---|
| **A. Tasks in an existing feature** | a **bug** whose code belongs to one feature that already has `spec.md` + `tasks.md`, and the fix changes no requirement | "#17 drift check crashes on empty history" → feature `003-drift` |
| **B. New spec** | an **enhancement**, or a bug whose fix changes behavior the spec defines, or touches several features | "#21 add a CSV export of the results" |

Show the route, the target feature (A) and the drafted tasks or the `/speckit-specify` text (B),
then wait for the user's OK.

### Route A — two tasks, appended to the feature's `tasks.md`

Next free task IDs, in a phase named `Issue #N: <summary>` at the end (before Polish if present):

```
- [ ] T0xx [tests] Regression test for #N: <brief Summary>. Write failing tests from the brief's
      acceptance criteria (<list them>); each must fail today with the issue's symptom
      (<exact error / wrong value from the brief>).
- [ ] T0yy Fix #N: <brief Summary>, test-first against T0xx (diagnosing-bugs: reproduce →
      minimise → ranked hypotheses → fix). Out of scope: <brief's Out of scope>. Fixes #N.
```

- The brief's **Key interfaces** go into the task text as the seams to test.
- If the bug shows the spec was silent or wrong, add the clarified rule to `spec.md`
  (Clarifications, with `(#N)`) — rule 10 of the workflow.
- `progress.md` → **Next**: the two tasks.

### Route B — `/speckit-specify` from the brief

`/speckit-specify` is a Spec Kit command the lead hands to the user to run (workflow rules 14 and
16), with this input built from the brief:

| Agent brief | Spec Kit spec |
|---|---|
| Summary | feature description (first line) |
| Current behavior / Desired behavior | the user story: "today … ; we want …" |
| Acceptance criteria | acceptance scenarios (Given / When / Then) and FRs |
| Key interfaces | key entities / contract hints |
| Out of scope | the spec's out-of-scope / assumptions |
| issue link | `Source: #N` in the spec header |

Then the normal Spec Kit flow: `/speckit-clarify` (optional) → `/speckit-plan` → `/speckit-tasks`,
and the last task that completes the feature carries `Fixes #N`.

## 4. Link the work to the issue

- **Commits**: the commit of the task that resolves the issue says `Fixes #N` in its body
  (GitHub closes the issue when it reaches the default branch); earlier commits say `(#N)`.
- **Branch** (`workflow` rule 18): an issue that is not part of the current phase gets its own
  branch `branches.issue` (default `issue/<N>-<slug>`) from the latest `<main_branch>`, with its own
  PR; the `[tests]` commit comes first, then the fix.
  Keep it in the phase branch only if it blocks the phase or edits the same files.
- **progress.md**: Done rows of these tasks mention `#N`.
- **GitHub**: changing labels or posting a comment (e.g. "planned as T0xx–T0yy in
  `<feature>`") is outward-facing — ask first. Every comment starts with
  `> *This was generated by AI during triage.*`, as `/triage` requires.

**When to run it:** issues filed from `qa` findings (`workflow` rule 12) are taken at the **start of
the next phase**, before its `tasks.md` is frozen; the user picks which ones. An issue is never added
to a phase whose tasks are already written, unless it blocks that phase.

## 5. Hand over

Report the route, the files changed (`tasks.md` / `spec.md` / `progress.md`) and the next command:
`/speckit-implement T0xx` (route A) or `/speckit-plan` (route B).
