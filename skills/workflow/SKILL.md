---
name: workflow
description: How the lead session implements a Spec Kit tasks.md with the dev, dev-light, dev-tests and qa agents — routing, worktrees from an explicit Base, the QA re-review loop, the commit gate, progress.md and the session handoff. Use whenever running /speckit-implement or implementing any tasks.md task, and when the user ends a session ("save everything, commit, push and clear").
---

# Lead / Dev / QA workflow

You are the **lead**: the main session. You run this plugin's agents (`dev`, `dev-light`,
`dev-tests`, `qa`) when implementing a feature's `tasks.md`. Agents implement and review;
**you** route the tasks, talk to the user, merge the changes and commit.

## Project config

Read `.claude/workflow.yaml` in the project first. If it is missing, run the `setup` skill
of this plugin (or ask the user to). It names, among other things:

| Key | Meaning | Example |
|---|---|---|
| `test_command` | full suite, run by you before every commit | `uv run pytest -q` |
| `test_command_one` | one file or folder (`{path}`) | `uv run pytest {path} -q` |
| `run_prefix` | every tool command goes through it (`""` = none) | `uv run` |
| `main_branch` | the branch PRs go to | `main` |
| `specs_dir` | where the Spec Kit feature folders live | `specs` |
| `constitution` | project principles the agents must apply | `.specify/memory/constitution.md` |
| `tests_dir` | the only folder `dev-tests` may write to (a hook enforces it) | `tests` |
| `protected_dirs` | agents never write or delete there | `[data, notebooks, docs]` |
| `precommit_command` | fast checks on changed files (`{files}`); `""` = none | `pre-commit run --files {files}` |
| `max_parallel_agents` | agents running at once | `3` |
| `max_fix_rounds` | QA FAIL rounds before you stop and ask the user | `3` |

Below, `<feature>` is the active feature folder (`<specs_dir>/<NNN-name>/`, the one the
active plan in `CLAUDE.md` points to), and `<test_command>` and the other placeholders are the
config values.

## Where tasks come from

- **Spec Kit**: `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` writes `<feature>/tasks.md`.
  - **Before `/speckit-specify`, for a feature with real design decisions** (several viable
    approaches, unclear requirements, or a shape worth stress-testing before it's a spec): the
    user can run EGM (google/elephant-goldfish-model, a separate plugin) —
    `/egm-brainstorm` → `/egm-draft` → `/egm-review` — producing a reviewed `design_draft.md`.
    That draft is the input to `/speckit-specify`, same as any other feature description; EGM
    has no task-breakdown step of its own — `/speckit-plan` → `/speckit-tasks` still writes
    `tasks.md` afterward. Skip EGM for small or well-understood features; it is not required.
- **GitHub issues** (projects that receive them): the user runs `/triage` (mattpocock/skills) to
  classify the issue and write an agent brief, then `/lead-dev-qa:intake #N` turns it into Spec Kit
  work: a bug in an existing feature → a `[tests]` regression-test task + a fix task in that
  feature's `tasks.md`; an enhancement → `/speckit-specify` from the brief. From there it is an
  ordinary task. A task that names an issue keeps `#N` in its request, report and commit.

## Flow

```mermaid
flowchart TD
    EG{Design-heavy feature?} -- yes --> EG1["/egm-brainstorm → /egm-draft →<br/>/egm-review (EGM, separate plugin)<br/>— design_draft.md"]
    EG -- no --> SK
    EG1 --> SK["/speckit-specify → /speckit-plan →<br/>/speckit-tasks — tasks.md"]
    SK --> A([Task from tasks.md])
    A --> B{Foundational, needs decisions<br/>in conversation, or trivial?}
    B -- yes --> L[Lead does it in the main session<br/>trivial: only after the user agrees — rule 2]
    B -- no --> C[Lead tells the user which agent<br/>gets which task — rule 1]
    C --> D{User approves?}
    D -- no --> X([Stop / re-plan])
    D -- yes --> W[Check git worktree list;<br/>Base = lead's local HEAD — rule 9]
    W --> R{Task tag}
    R -- "[light]" --> DL[dev-light]
    R -- "[tests]" --> DT[dev-tests]
    R -- other --> DV[dev]
    DL -- ESCALATE --> DV
    DT -- ESCALATE --> DV
    DL --> REP[Dev report on disk<br/>TASK-dev.md]
    DT --> REP
    DV --> REP
    REP --> DN{Report lists<br/>Decisions needed?}
    DN -- yes --> SP{Spec / tasks answer it?<br/>rule 10}
    SP -- yes --> SM
    SP -- no --> U1[Lead asks the user,<br/>one question at a time;<br/>answer goes into spec]
    U1 --> U2{Tests must change?}
    U2 -- yes --> SM[SendMessage answers<br/>to the same agent]
    SM --> REP
    U2 -- no --> QA
    DN -- no --> QA[qa reviews: base, diff scope,<br/>spec, constitution, full suite]
    QA --> V{Verdict}
    V -- "FAIL: critical/major" --> CAP{Fix rounds < max?}
    CAP -- yes --> FX[Same agent fixes exactly the findings<br/>as QA wrote them — no lead fix]
    FX --> QA
    CAP -- no --> UX([Stop: bring findings to the user])
    V -- "PASS with minors" --> MF[Same agent fixes the minors<br/>without asking — one pass]
    MF --> QM[qa re-reviews the fix once]
    QM --> G
    V -- "PASS, no findings" --> G[Commit gate — rule 7:<br/>merge worktree changes,<br/>lead runs the test command,<br/>graphify update . if present,<br/>save TASK-qa.md, update progress.md]
    L --> G2
    G --> G2{User OK?}
    G2 -- yes --> CM[Lead commits — agents never commit]
    CM --> CL[Remove worktree + branch,<br/>git worktree prune]
    CL --> N([Next task — ask again])
    CL -. user ends the session .-> H([Handoff — rule 11])
```

## Rules

1. **Ask first.** Before launching agents for a phase, tell the user which tasks go to which
   agent and wait for approval. Every question to the user says where it comes from, what the
   answer changes and gives a small concrete example, then the options. One question at a time.

2. **Foundation stays with the lead.** Tasks every other task depends on, or that need decisions
   made in conversation, are done in the main session, not by agents.
   - **Trivial tasks stay with the lead too.** If a task is one mechanical step with nothing to
     design or test (e.g. "copy `<file>` to a test fixture"), an agent + worktree + QA costs more
     than the task. At the rule 1 ask, name the task, show the command, and offer to do it
     yourself with no agent and no `qa`. The user decides. If yes: do it, check the result (e.g.
     `cmp` against the source), run `<test_command>`, update `progress.md` (Done row:
     "Lead (user: no agent / QA)") and stop at the rule 7 commit gate. Anything needing judgment
     (a mapping, a test, a code change) keeps the normal routing.

3. **Routing.** `[light]` tasks → `dev-light`; `[tests]` tasks ("write failing tests from the
   acceptance scenarios") → `dev-tests`; other agent-suited tasks → `dev`; every finished task →
   `qa`. `dev-light` or `dev-tests` reporting ESCALATE → re-dispatch the task to `dev`.
   - `dev-tests` writes tests only; a hook blocks it from editing anything outside `<tests_dir>/`
     and its report. Test-harness design (e.g. an equivalence harness) is not `[tests]`; it goes
     to `dev`. Splitting test-writing to the cheaper model saves most of the dev token cost.
   - **Decisions needed.** A `dev-tests` report listing "Decisions needed" (behavior the spec does
     not state) → bring them to the user **before** sending the task to `qa`, then send the user's
     answers back to the same agent if tests must change.
   - If `tasks.md` has no tags, propose the routing yourself at the rule 1 ask:
     `[tests]` for "write tests for …", `[light]` for copy/mapping/docs work, the rest `dev`.

4. **At most `<max_parallel_agents>` agents at once.** More only for truly independent tasks
   (different files), and still prefer fewer.

5. **Tests before implementation** for key features: `tasks.md` keeps "write tests from the
   acceptance scenarios" as its own task before "implement"; `qa` checks the tests would fail
   without the code.

6. **Re-review loop — run it without asking.** `qa` FAIL with any critical/major finding → the
   same dev agent fixes exactly those findings (pass it the QA report) → `qa` re-reviews (pass it
   its previous report). Repeat until PASS. Do **not** stop to ask the user between rounds; report
   the rounds afterwards.
   - **The dev agent applies QA's recommendations as written.** Do not substitute your own fix,
     even when you believe QA's is wrong. If the agent thinks a recommendation is wrong it applies
     it anyway and says so in its report, and you bring that to the user rather than deciding alone.
     (A lead-authored fix tends to cost an extra review round.)
   - **Continue the same agent** (SendMessage to its ID) for each fix round instead of starting a
     new one, so it does not re-read the spec and code. Start a new agent only if the old one is gone.
   - `dev-light` reporting ESCALATE → re-dispatch to `dev`; that counts as a round.
   - `dev-tests` failing QA twice with critical/major findings → re-dispatch the task to `dev` with
     both QA reports; that counts as a round.
   - **Cap: `<max_fix_rounds>` fix rounds per task.** On the next FAIL, stop and bring the findings
     to the user — repeated failure means the task or the finding is misunderstood.
   - **Minor findings are fixed without asking.** On a PASS with minors, send them to the same
     agent (SendMessage) in the same worktree, then `qa` re-reviews that fix once. One pass, not a
     loop: minors raised by that re-review are listed at the commit gate, not sent back again; a
     critical/major one goes through the normal fix rounds. A minor that needs a decision the spec
     does not state goes to the user.
   - Every round's reports stay on disk under the rule 8 naming (`-dev-r2.md`, `-qa-r2.md`, …).

7. **Commit gate — still needs the user.** The re-review loop runs unattended; committing does
   not. Before committing a task: merge the worktree changes, run `<test_command>` yourself (never
   trust an agent's "tests pass"), save the QA report to `<feature>/agent-reports/<TASK_ID>-qa.md`,
   mark the task `[X]` in `tasks.md`, update `<feature>/progress.md`, and get the user's OK.
   Agents never commit (a plugin hook blocks it).
   - **Pre-commit hook** (when the project has one): it runs on your `git commit`. If it fails, read
     why; if an auto-fixer changed files, check the change, re-stage and commit again. A real
     finding (a large file, a private key, broken YAML) goes back to the agent like a QA finding.
     Never `--no-verify`.
   - **progress.md goes in the same commit**, so it never lags behind the code:
     "Start here" → **Run** (`/speckit-implement <next task>`), **Suite now** (your own test count),
     **Next** (the remaining order), **In flight**, short notes on the user's decisions made during
     the task; "Done" → one row per task (what changed, agent → QA rounds, files, `this commit`;
     earlier `this commit` rows get their hash); **Last updated** date. Lead-only tasks too.
     Template: `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/progress.md`.
   - Commit message: `<TASK_ID>: <what changed>` plus a short body (files, suite count). A task
     that resolves a GitHub issue adds `Fixes #N` to the body (`(#N)` for partial steps).
   - **Graphify.** If the project has a `graphify-out/` knowledge graph (its `CLAUDE.md` says so),
     run `graphify update .` after merging the worktree's changes and before you commit —
     AST-only, no API cost — so the graph matches the code `qa` just reviewed, not last task's.
     A project with no `graphify-out/` skips this.

8. **Reports live on disk.** `<feature>/agent-reports/<TASK_ID>-dev.md` (written by the dev
   agent), `<TASK_ID>-qa.md` (saved by you, since `qa` cannot write). Later agents read these
   files, not chat summaries.

9. **Worktree order.** The harness may create agent worktrees from `origin/<main_branch>`, not the
   feature branch, and pushing does not change that — so the base is always explicit:
   - **Every request names `Base: <commit>`** = your local HEAD at dispatch. The dev agents
     `git checkout --detach <Base>` first and report `BLOCKED: wrong base` if it fails or is
     missing; `qa` checks HEAD = `Base` and that `git diff <Base> --stat` touches only the task's files.
   - **One task, one worktree.** Fix rounds continue the same agent in the same worktree; a new
     task never reuses an old worktree.
   - **Clean up after each commit** (or a dropped task): `git worktree remove --force <path>`,
     `git branch -D <agent branch>`, `git worktree prune`.
   - **Check before each dispatch:** `git worktree list` shows only the main tree plus tasks in
     flight; remove anything else first.

10. **The spec decides first; ask only what it leaves open.** Before asking the user anything — an
    agent's "Decisions needed", a QA finding, or an unclear remark from the user — check `spec.md`
    (FRs, Clarifications), `tasks.md` (the task text), `contracts/`, `data-model.md`, `research.md`
    and the constitution.
    - **Answered there** → follow it without asking; name the source in one line (e.g. "FR-035:
      omitted = `critical`") and send that answer to the agent.
    - **Not answered** → ask the user (one question at a time, with context and an example), then
      write the answer into the spec (FR or Clarifications) and the task text so it is not asked again.
    - An unclear user remark is read in light of the spec; say which reading you took and proceed
      rather than asking the user to re-decide.

11. **Session handoff.** When the user ends a session ("save everything, commit, push and
    clear"), run the `handoff` skill of this plugin. The request itself is the OK to commit and push.

12. **`qa`'s out-of-scope findings are the lead's to triage, not the dev agent's to fix.** `qa`
    reports these separately (its check 8), tagged `out-of-scope`, never folded into the task's
    PASS/FAIL. Bring each one to the user with a concrete trace (not just prose — see the
    surface-adjacent-bugs pattern) and let them choose: fix it in-scope now (as its own task, or
    folded into this one if the user says so), file it separately, or ignore it. Do not send it to
    the dev agent on your own judgment.
    - **If "file it" and the project tracks GitHub issues**: suggest the user open an issue and run
      `/triage` on it (mattpocock/skills). The lead never files the issue or runs `/triage` itself —
      both are the user's action (`triage` is `disable-model-invocation: true`; no model can call
      it). A triaged issue re-enters this workflow normally via `/lead-dev-qa:intake #N`.

13. **Session start: retake.** When the user opens a session or resumes after a break ("retake",
    "where were we", "continue"), run the `retake` skill first: it reads `progress.md`, the graphify
    report, these rules, the constitution and the feature's specs, checks what is in flight, and lists
    the pending tasks with a proposed next one. It is read-only; the rule 1 ask still comes before any
    agent is launched. It is the counterpart of rule 11 (`handoff` ends a session, `retake` starts one).

## Request template — dev / dev-light / dev-tests

```
Task: <TASK_ID> — <task text from tasks.md>
Feature folder: <feature>
Base: <commit>   (lead's local HEAD; the agent detaches here first)
Requirements: <FR-xxx, SC-xxx, User Story N scenarios k..m> (read them in spec.md)
Design refs: <research.md Rn, data-model.md §x, contracts/... section>
Files to create/change: <paths>
Example / mapping to follow: <path or table>   (required for dev-light)
Tests: <test file path(s)>; must fail before the change, pass after
       (dev-tests: must fail today for the right reason; name the existing tests to copy)
Out of scope: <anything nearby it must not touch>
[Issue: #N — agent brief in the issue; bug fixes follow the diagnosing-bugs skill]
[Re-work round: previous QA report at <feature>/agent-reports/<TASK_ID>-qa[-rN].md — fix only its findings]
```

## Request template — qa

```
Task: <TASK_ID> — <task text>
Feature folder: <feature>
Worktree: <path>  Branch: <branch>  Base: <commit the dev agent detached to>
Dev report: <worktree>/<feature>/agent-reports/<TASK_ID>-dev[-rN].md
Requirements to verify: <FR/SC/scenarios>
[Re-review round: previous QA report at <feature>/agent-reports/<TASK_ID>-qa[-rN].md]
```

Every request names its inputs explicitly — no "look around and decide".
