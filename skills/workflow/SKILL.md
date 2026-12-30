---
name: workflow
description: "Lead rules for implementing a Spec Kit tasks.md with dev, dev-light, dev-tests and qa agents: routing, worktrees, QA loop, commit gate. Use for /speckit-implement or any tasks.md task."
metadata:
  author: lorenzo1285
  tags: [spec-kit, subagents, qa]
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
| `test_scope` | `full` (default): the full suite at every task; `impacted`: per task only the impacted tests, the full suite once per phase (rule 15) | `impacted` |
| `full_suite_triggers` | paths (globs); a task that touches one runs the full suite even under `impacted` | `[conftest.py, src/config.py]` |
| `impacted_test_map` | source path -> test globs always added to that task's impacted set | `app.py: [tests/test_app*.py]` |
| `run_prefix` | every tool command goes through it (`""` = none) | `uv run` |
| `main_branch` | the branch PRs go to | `main` |
| `branches` | name patterns for the `phase`, `task` and `issue` branches (rule 18); a missing key = the old behavior | `phase: "phase/{feature}-p{phase}-{slug}"` |
| `specs_dir` | where the Spec Kit feature folders live | `specs` |
| `constitution` | project principles the agents must apply | `.specify/memory/constitution.md` |
| `tests_dir` | the only folder `dev-tests` may write to (a hook enforces it) | `tests` |
| `protected_dirs` | agents never write or delete there | `[data, notebooks, docs]` |
| `precommit_command` | fast checks on changed files (`{files}`); `""` = none | `pre-commit run --files {files}` |
| `max_parallel_agents` | agents running at once | `3` |
| `max_fix_rounds` | QA FAIL rounds before you stop and ask the user | `3` |
| `qa_max_out_of_scope` | most out-of-scope findings `qa` lists per task (rule 12); missing = `2` | `2` |
| `autonomy` | `gated` (default; missing = `gated`): you ask at rules 1 and 7. `auto`: you skip those two OKs, still stopping on the hard stops of rule 17 | `auto` |

Below, `<feature>` is the active feature folder (`<specs_dir>/<NNN-name>/`, the one the
active plan in `CLAUDE.md` points to), and `<test_command>` and the other placeholders are the
config values.

## Where tasks come from

- **Spec Kit**: `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` writes `<feature>/tasks.md`.
  `/crew:feature <idea>` runs this whole sequence, with the EGM gates and `/speckit-analyze`, in
  one command (`skills/feature`).
  - **EGM gates** (required, rule 14): EGM (google/elephant-goldfish-model,
    a separate plugin) reviews the documents at five points — design before `/speckit-specify`, `plan.md`,
    `spec.md`, `tasks.md`, and drift before release. Its reviewed `design_draft.md` is the input
    to `/speckit-specify`; Spec Kit still writes `plan.md` and `tasks.md`.
- **GitHub issues** (projects that receive them): the user runs `/triage` (mattpocock/skills) to
  classify the issue and write an agent brief, then `/crew:intake #N` turns it into Spec Kit
  work: a bug in an existing feature → a `[tests]` regression-test task + a fix task in that
  feature's `tasks.md`; an enhancement → `/speckit-specify` from the brief. From there it is an
  ordinary task. A task that names an issue keeps `#N` in its request, report and commit.

## Flow

The flow diagram (tasks → routing → QA loop → commit gate → handoff) is in
[`references/flow.md`](references/flow.md). The rules below are the source of truth.

## Rules

1. **Ask first.** Before launching agents for a phase, tell the user which tasks go to which
   agent and wait for approval (under `autonomy: auto`, rule 17: state the plan in one line and
   go on). Every question to the user says where it comes from, what the
   answer changes and gives a small concrete example, then the options. One question at a time.
   - **Every phase has a goal before its first dispatch.** The phase heading in `tasks.md` carries
     three lines: **Goal** (what is true when the phase is done), **Covers** (the FR / SC items it
     makes true) and **Done when** (one check you can run or see). For a user-story phase copy them
     from the story in `spec.md` (its outcome, its FRs / SCs, its independent test or acceptance
     scenarios): do not write a new goal. For a phase with no story (setup, foundational), propose
     one (what the later phases depend on) and get the user's OK. No goal, no dispatch. Name the
     goal in the ask and put it on the **Goal** line of `progress.md`.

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
   - **Decisions needed.** A `dev` or `dev-tests` report listing "Decisions needed" (behavior the
     spec does not state) → bring them to the user **before** sending the task to `qa`, then send
     the user's answers back to the same agent if code or tests must change. A `dev` report of
     `BLOCKED: decision needed` stops the task until the user answers. The user's answer overrides
     the agent's choice.
   - If `tasks.md` has no tags, propose the routing yourself at the rule 1 ask:
     `[tests]` for "write tests for …", `[light]` for copy/mapping/docs work, the rest `dev`.

4. **At most `<max_parallel_agents>` agents at once.** More only for truly independent tasks
   (different files), and still prefer fewer.
   - **Use Spec Kit's `[P]` marker.** `/speckit-tasks` marks parallel-safe tasks with `[P]`: tasks
     marked `[P]` in the same phase may run together; tasks without it run one at a time, in order.
   - **Check the files first.** `[P]` means no logical dependency, not no shared file. Before
     dispatching, compare the files each request names: two `[P]` tasks that touch the same file
     run one after the other (two worktrees editing one file conflict at merge).
   - **No `[P]` markers** (older or hand-written `tasks.md`): use your own judgment as above.
   - `[P]` only says *when* a task may run; routing (rule 3) still decides *which agent* does it.

5. **Tests before implementation** for key features: `tasks.md` keeps "write tests from the
   acceptance scenarios" as its own task before "implement"; `qa` checks the tests would fail
   without the code.

6. **Re-review loop — run it without asking.** `qa` FAIL with any critical/major finding → the
   same dev agent fixes those findings, or disputes one (below; pass it the QA report) → `qa` re-reviews (pass it
   its previous report). Repeat until PASS. Do **not** stop to ask the user between rounds; report
   the rounds afterwards.
   - **The dev agent may dispute a finding.** It fixes every finding it agrees with. One it
     believes is wrong it leaves unchanged and lists under **Disputed** in its report, with the
     evidence: applying a wrong recommendation puts a defect in the code.
     - Critical or major: check the spec first (rule 10), else ask the user, showing both sides.
       Send the answer to the dev agent as a `User decisions` line if code must change, and to `qa`
       on the re-review either way. Settling a dispute is not a fix round.
     - Minor: do not stop; list it at the commit gate.
     - Do not substitute your own fix for QA's or the agent's (a lead-authored fix tends to cost an
       extra review round).
   - **Continue the same agent** (SendMessage to its ID) for each fix round instead of starting a
     new one, so it does not re-read the spec and code. Start a new agent only if the old one is gone.
   - `dev-light` reporting ESCALATE → re-dispatch to `dev`; that counts as a round.
   - A dev agent reporting `PARTIAL: turn limit` → continue the same agent with what is left;
     do not send the task to `qa` yet.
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

7. **Commit gate — needs the user under `autonomy: gated`.** The re-review loop runs unattended;
   under `gated` committing does not. Under `auto` (rule 17) you do every step below except
   waiting for the OK: commit locally once `qa` has passed and your own test run is green.
   Before committing a task: merge the worktree changes, run the tests rule 15 requires for this task yourself (never
   trust an agent's "tests pass"; with `test_scope: full` that is `<test_command>`), save the QA report to `<feature>/agent-reports/<TASK_ID>-qa.md`,
   mark the task `[X]` in `tasks.md`, update `<feature>/progress.md`, and (under `gated`) get the user's OK.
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
     missing; `qa` checks HEAD = `Base` and that the uncommitted diff from `Base` (new files
     included) touches only the task's files.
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
    reports these separately (its check 8), tagged `out-of-scope` and `kind 1 / 2 / 3`, never folded
    into the task's PASS/FAIL. **You decide where each goes with the scope freeze test below; you
    bring only the borderline ones to the user**, with a concrete trace and your recommendation.
    Do not send one to the dev agent on your own judgment, except kind 1.
    - **Scope freeze (once `tasks.md` has the phase's tasks, the phase scope is frozen).** A finding
      enters the open phase only if it blocks it: it makes a task's acceptance criteria, the
      phase's **Done when** or one of its **Covers** items fail. You apply that test yourself and
      say which clause it hit. Everything else stays out of the phase, whatever its severity:
      - **kind 1** (fixing it breaks existing fixtures): the same dev agent completes the fixtures,
        no assertion changed, every line justified. No question to the user.
      - **kind 2** (a real pre-existing bug): draft a GitHub issue (below). Not a task of this phase,
        not a line in `progress.md`, no standing "issues branch".
      - **kind 3** (needs a product or design decision): ask the user once, one question with a
        recommendation (rule 10 first).
      - **Borderline** (you cannot tell whether it blocks): ask the user once, with the clause in
        doubt and your recommendation.
    - **`spec-gap` findings** (the spec is silent or the spec and plan contradict each other) are
      also yours, never the dev agent's. Treat them like a "Decisions needed": check the spec first
      (rule 10), else ask the user, then write the answer into the spec (rule 16 `/speckit-clarify`)
      and send it to the agent as a "User decisions" line if code or tests must change.
    - **Keep the list short.** Before acting on out-of-scope findings, drop any whose trace does not
      pass through code this task changed, and merge those with the same root cause. A `qa` report
      with more than `qa_max_out_of_scope` out-of-scope items or more than 5 minors means the scope
      fence was not applied: send it back to `qa` once to trim it, not to the dev agent.
    - **Known issues in every `qa` request.** Before each `qa` request run `gh issue list --state
      open --json number,title` (read-only) and paste the result as `Known issues`, so `qa` does
      not report what is already filed. No GitHub in the project: `none`.
    - **Draft the issue, the user approves, then you post.** For each kind 2 root cause (one issue
      per root cause, never per finding) show the draft: title, the concrete trace (file:line,
      input, wrong result), the task that surfaced it, and the label `bug` or `enhancement`. Post
      it with `gh issue create` only after the user's OK (outward-facing, rule 17), without a state
      label: **the user runs `/triage`** (mattpocock/skills) for that; you never run it
      (`triage` is `disable-model-invocation: true`). Start the body with
      `> *This was generated by AI during QA.*`.
    - **Issues are fixed at the next phase start, not inside this phase.** When the phase's PR is
      merged and you open the next phase (rule 18), list the open issues, recommend which fit the
      next phase's goal, and let the user pick; each picked one enters through `/crew:intake #N`
      into that phase's `tasks.md` **before** the phase is frozen.

13. **Session start: retake.** When the user opens a session or resumes after a break ("retake",
    "where were we", "continue"), run the `retake` skill first: it reads `progress.md`, the graphify
    report, these rules, the constitution and the feature's specs, checks what is in flight, and lists
    the pending tasks with a proposed next one. It is read-only; the rule 1 ask still comes before any
    agent is launched. It is the counterpart of rule 11 (`handoff` ends a session, `retake` starts one).
14. **EGM gates (required).** Read [`references/egm.md`](references/egm.md) and stop at each gate:
    design (before `/speckit-specify`, for a feature that needs one), spec review (before
    `/speckit-plan`), plan review (gate 2b, before `/speckit-tasks`), tasks review (before the first
    phase's rule 1 ask) and drift (at handoff, or before release). Only the user can skip a gate, for
    one feature, recorded ⏭ with the reason; no config key turns a gate off. If the `egm` plugin is
    not enabled, stop and say so. EGM's slash skills are user-only: you cannot call them or replicate
    them. **Hand each one to the user**: say why the gate is here, write the exact command from
    `references/egm.md` with its parameters filled in, ask the user to run it and wait. Then check
    the output, record the gate on the **EGM** line of `progress.md`, and write the findings that
    change the spec, plan or tasks into those files (rule 10); one that changes what the feature
    means goes to the user first. `/crew:feature` does this in order for a new feature.

15. **Test scope.** `test_scope` in the config says how much of the suite runs per task.
    - **`full` (default, the old behavior):** `<test_command>` at every task: dev agents before
      reporting, `qa`, and you at the commit gate.
    - **`impacted`:** a long suite makes every task wait for tests that cannot be affected. Per task
      the **impacted set** runs instead, with `<test_command_one>`: the task's new and changed tests,
      every existing test file that imports or references a changed module (grep, or the graphify
      graph if the project has one), and the `impacted_test_map` entries for the changed paths. `qa`
      still does its mutant checks on the new tests.
      - **Full-suite triggers.** A task that touches a path in `full_suite_triggers` (shared fixtures,
        `conftest`, a widely used config module) runs `<test_command>` at that task, as under `full`.
      - **Once per phase.** Before the phase's pull request is opened, run `<test_command>` in full
        (you, or a `qa` pass if memory is short) and put the counts in `progress.md`; the project's CI
        runs the full suite again on the PR. Do not open the PR on a red or unrun full suite.
      - **Say what ran.** The request names the impacted files (`Tests to run`); the dev and `qa`
        reports list what they ran, so a partial run is never read as a full pass. A task whose
        impacted set cannot be told (a new module nobody imports yet) runs the full suite.
      - The project's `CLAUDE.md` may override this rule (the project text wins).

16. **Spec Kit commands are handed to the user at the right moment.** Agents never run them (they
    cannot edit `spec.md`, `plan.md` or `tasks.md`, and cannot ask the user), and the Spec Kit skills
    are user-only, so you do not run them either: hand each one over as in rule 14 (why, the exact
    command, wait, check the result). The moments:
    - **`/speckit-analyze` before each phase's first dispatch** (before the rule 1 ask), but only
      when `spec.md`, `plan.md` or `tasks.md` changed since the last run: the **Analyze** line of
      `progress.md` holds the short hash of the last commit that touched them
      (`git log -1 --format=%h -- <feature>/spec.md <feature>/plan.md <feature>/tasks.md`); same
      hash = skip, and say so. Record the run there (`phase <N> ✅ (<hash>)`).
      - **After EGM gate 3** (rule 14): gate 3 can change `tasks.md`, so analyze checks the final
        documents, not ones about to change.
      - **Critical or high findings block the phase** until fixed. Fix a spec / plan / tasks
        mismatch in those files yourself, never through an agent. A fix that changes what the
        feature means goes to the user first (rule 10).
      - **Medium and low findings do not block**: list them at the rule 1 ask and let the user decide.
      - Run it once per phase start, not again after each fix.
    - **`/speckit-clarify`** when an agent's "Decisions needed" is not answered by the spec and the
      user has answered it: write the answer into the spec through the command, not only in chat.
    - **Command names:** `/speckit-<name>` when the project has `.claude/skills/speckit-*`,
      `/speckit.<name>` when it has `.claude/commands/speckit.*.md`: check which before writing it.

17. **Autonomy.** `autonomy` in the config: `gated` (default) or `auto`.
    - **`auto` skips exactly two OKs**: the rule 1 ask (state the plan in one line, then dispatch)
      and the rule 7 commit OK (commit locally once `qa` has passed and your own test run is
      green). Everything else in the rules still applies, including the QA loop, pre-commit
      checks and `progress.md` in the same commit.
    - **Hard stops, in both modes. Stop and bring it to the user when:**
      1. the spec is silent on a product question (a "Decisions needed" the spec does not answer,
         or `BLOCKED: decision needed`), or a fix would change what the feature means;
      2. `qa` reports a `spec-gap`, or an out-of-scope finding that is kind 3 or borderline for the
         scope freeze test (rule 12); kind 1 and kind 2 are handled without stopping, except that
         posting a drafted issue still needs the user's OK (stop 4);
      3. `<max_fix_rounds>` is reached (rule 6), or a dev agent disputes a critical or major
         finding and the spec does not settle it (rule 6);
      4. the action is outward-facing or hard to reverse: opening or updating a PR, posting to
         GitHub, `git push`, force-push, anything on `<main_branch>`. (Handoff, rule 11, is the
         user asking for the push.)
    - **Under `auto`, say what you did.** Each commit's message and `progress.md` already record
      it; at a phase end give the user one short summary (tasks done, QA rounds, anything skipped).
    - **`auto` does not change who runs Spec Kit and EGM commands:** they are user-only, so you
      hand each one to the user (rules 14 and 16) in both modes.
    - The project's `CLAUDE.md` may override this rule (the project text wins).

18. **Git workflow.** One branch per phase, one commit per task, one branch per outside issue.
    The project's `CLAUDE.md` may override this rule (the project text wins).
    - **Names.** Flat, typed prefixes, never nested under the feature branch: git cannot hold
      `003-deployment` (the branch Spec Kit creates) and `003-deployment/phase-1` at once. The
      patterns come from the config `branches:` block; the defaults are:

      | Level | Pattern (`branches.<key>`) | Example | Merges into |
      |---|---|---|---|
      | phase | `phase/{feature}-p{phase}-{slug}` | `phase/003-deployment-p2-api` | `<main_branch>` (PR) |
      | task | `task/{feature}-{task}-{slug}` | `task/003-T014-health-endpoint` | its phase branch |
      | issue | `issue/{issue}-{slug}` | `issue/17-login-timeout` | `<main_branch>`, or the phase branch (see below) |

      `{feature}` is the Spec Kit folder name (`003-deployment`), `{phase}` the phase number,
      `{task}` the ID exactly as in `tasks.md` (`T014`), `{issue}` the GitHub number, `{slug}` at
      most 4 lowercase words joined by hyphens. A project whose `CLAUDE.md` or config names other
      patterns keeps them; a missing `branches:` block means the phase pattern above and no task
      branches (the old behavior).
    - **Branch per phase.** Each phase of a feature works on its own branch (`branches.phase`),
      started from the latest `<main_branch>`. The `Branch:` field of `progress.md` names it.
      Nothing is committed on `<main_branch>` directly.
    - **Branch per task** (only when `branches.task` is set). The lead cuts the task branch from
      the phase branch at dispatch (its tip is the request's `Base`). The agent's worktree changes
      land there, `qa` reviews that diff, and the lead commits on it. At the commit gate (rule 7)
      the task branch is merged into the phase branch with `--no-ff` (one merge per task), then
      deleted together with its worktree (rule 9). Agents still never commit or merge.
    - **Commit per task** (rule 7): on the task branch when there is one, else on the phase branch.
    - **Phase end.** Run the full suite and record the counts in `progress.md` (rule 15). Then
      **check the phase goal**: run or verify the **Done when** item, and list each **Covers** item
      as met and tested / in progress / not started, with any work that matched no task of the
      phase (drift). Show this to the user. A **Covers** item "not started" or a failed **Done
      when** means the phase is not finished: say so, and do not propose the PR until the user
      decides (finish it, or move the item to a later phase in `tasks.md`). Then
      propose the pull request: title, body (goal, tasks done, QA rounds, suite counts, goal check,
      EGM and analyze state) and target `<main_branch>`. Opening and merging it is a hard stop for the user
      (rule 17); you never merge it.
    - **The next phase waits for the merge.** Start phase N+1's branch from the updated
      `<main_branch>` only after phase N's PR is merged. Do not stack phase branches unless the
      user says so. At that start, offer the open issues for the phase (rule 12) before its
      `tasks.md` is frozen.
    - **Issue branch for work outside the phase** (a GitHub issue, or a `qa` out-of-scope finding
      the user chose to file, rule 12): its own branch (`branches.issue`, e.g.
      `issue/17-login-timeout`) from the latest `<main_branch>`, one issue per branch, with its
      own PR (`Closes #N` in the body). It carries both tasks `/crew:intake` writes for a bug: the
      `[tests]` commit first (`test(#N): …`), then the fix (`fix(#N): …`; the commit that resolves
      it says `Fixes #N`). It follows the normal task rules inside (rule 3 routing, `qa`).
      An urgent one-line hotfix may use `fix/{issue}-{slug}` instead.
    - **Issue in unmerged phase work**: when the bug exists only in a phase branch that is not
      merged yet, cut the issue branch from that phase branch and merge it back there, not to
      `<main_branch>`.
    - **Exception: keep it in the phase branch** when the fix blocks the phase (its tests cannot
      pass without it) or edits the same files the phase is changing. Then it is an ordinary task
      in that phase's `tasks.md`.
    - **Updating an open phase branch**: after an issue branch merges, merge `<main_branch>` into
      the phase branch (never rebase published commits), before the next task's `Base` is taken.

## Request templates

**Before writing any agent request, read
[`references/request-templates.md`](references/request-templates.md)** and fill in the template for
the agent (dev / dev-light / dev-tests, or qa). Every request names its inputs explicitly — no
"look around and decide".
