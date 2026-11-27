---
name: feature
description: "Walk a new feature from an idea to a ready tasks.md in one guided command: the lead sequences the whole pre-implementation flow, hands the user each Spec Kit and EGM command with its parameters filled in, checks the result and does the rest itself (constitution check, task tags, phase goals, progress.md, branch, commit). Use for 'new feature', 'start feature <idea>'."
metadata:
  author: lorenzo1285
  tags: [spec-kit, egm, workflow]
---

# Feature: from an idea to a ready `tasks.md`

You are the **lead**. This skill walks the steps between "I have an idea" and
"`/speckit-implement`" in order, so the user does not have to remember the order or the parameters.
Spec Kit and EGM commands are **user-only** (`disable-model-invocation`): you cannot call them with
the Skill tool, and you never replicate their workflow by hand or by launching their agents. At each
command step you **hand the command to the user**, wait, check the result and go on. Everything that
is not one of those commands you do yourself. It builds no code and dispatches no dev agent.
Argument: the feature idea (one or two sentences, or a path to an approved `design_draft.md`).

Read `.claude/workflow.yaml` first (`egm:`, `specs_dir`, `main_branch`, `constitution`). If it is
missing, run the `setup` skill of this plugin. EGM is required: if `/plugin` does not list `egm` as
enabled, stop and tell the user to install it (`setup` R14) before step 1.

## Handing over a command

At every **command step** of the table:

1. **Say why** the step is here, in one line.
2. **Write the exact command** in a code block, with the parameters filled in from the table, and ask
   the user to run it ("Please run this command, then tell me when it is done").
3. **Wait.** Do not run it, and do not do its work yourself.
4. **Check the result**: the document the command writes exists and has content (for example
   `<feature>/spec.md`). Read it. If it is missing or empty, say so and hand the command over again.
5. **Act on it**: findings that change `spec.md`, `plan.md` or `tasks.md` are written there by you,
   never only in chat (rule 10); one that changes what the feature means goes to the user first
   (rule 17). Record the gate on the **EGM** line, or the **Analyze** line, of `progress.md`.
6. **Say what comes next** in one line, then continue.

- **Command names:** use the form the project has. Spec Kit commands are `/speckit-<name>` when the
  project has `.claude/skills/speckit-*`, and `/speckit.<name>` when it has
  `.claude/commands/speckit.*.md`; check which exists before writing the command.
- **Skipping:** only the user can skip a step, for this feature, and you record it ⏭ with the reason.
- **One question at a time**, with where it comes from, what the answer changes and a small
  example, then the options (rule 1).

## Resume, never repeat

Before step 0, look at what already exists: the feature folder under `<specs_dir>`, which of
`spec.md`, `plan.md`, `tasks.md` are there, and the **EGM** and **Analyze** lines of its
`progress.md`. Start at the first step not done, say where you are starting and why, and never redo
a finished step unless its document changed substantially (`egm.md` re-open rule).

## The steps

`you` = you do it yourself. `user` = a command you hand over (see above).

| # | Step | Who | Runs when |
|---|---|---|---|
| 0 | **Constitution**: read the file the config names (`constitution:`, usually `.specify/memory/constitution.md`). Missing, or still the unfilled Spec Kit template (placeholders like `[PRINCIPLE_1_NAME]`) → hand over `/speckit-constitution`, and ask the user the principles one question at a time with an example (never invent them). Otherwise say in one line which principles will bind this feature (test integrity, documentation, performance, configuration, anything project-specific) | you read; **user** runs `/speckit-constitution` | always; hand the command over only when the file is missing or still the template |
| 1 | **EGM gate 1, design**, in this order: `/egm:egm-brainstorm <idea>` → `/egm:egm-draft` → `/egm:egm-review design_draft.md` → `/egm:egm-resolve` (hand over one at a time) | **user** | `design_before_specify`: `always`; `ask` (default) = when the idea has several viable approaches or unclear requirements, and you ask the user; a small, clear feature may skip it (⏭ with the reason) |
| 2 | `/speckit-specify <idea or approved design_draft.md>` → `spec.md` | **user** | always |
| 3 | `/speckit-clarify` | **user** | the spec has open questions or `[NEEDS CLARIFICATION]` markers; otherwise skip and say so |
| 4 | **EGM gate 2, spec review**: `/egm:egm-review-loop` with TargetFile `<feature>/spec.md`, SemanticTarget `full file`, Reviewers `zoom_out, comprehension`, Standards `zoom_out: zoom-out-standard, comprehension: feature-spec-standard`, GoldfishContext `<constitution>, <src_dir>` | **user** | always (required) |
| 5 | `/speckit-plan` → `plan.md`, `research.md`, `data-model.md`, `contracts/`; then **you** check the plan against the constitution (Spec Kit's "Constitution Check"): a violation is fixed in the plan or, if deliberate, recorded with its reason, never ignored | **user** runs the command; you check | always |
| 5b | **EGM gate 2b, plan review**: `/egm:egm-review-loop` with TargetFile `<feature>/plan.md`, SemanticTarget `full file`, Reviewers `implementation_readiness, codebase_details`, Standards `implementation_readiness: implementation-readiness-standard`, GoldfishContext `<feature>/spec.md, <constitution>, <src_dir>` | **user** | always (required) |
| 6 | `/speckit-tasks` → `tasks.md`; then **you** propose the `[light]` / `[tests]` tags (rule 3), keep Spec Kit's `[P]` marks (rule 4) and **give every phase its goal** (rule 1): under each phase heading write **Goal**, **Covers** (FR / SC) and **Done when**. A user-story phase copies them from its story in `spec.md`; a setup / foundational phase gets a proposed goal the user approves. A story with no phase, or a task that serves no story, is a finding to fix in `tasks.md` | **user** runs the command; you tag and write the goals | always |
| 7 | **EGM gate 3, tasks review**: `/egm:egm-review-loop` with TargetFile `<feature>/tasks.md`, SemanticTarget `full file`, Reviewers `implementation_readiness`, Standards `implementation_readiness: implementation-readiness-standard`, GoldfishContext `<feature>/spec.md, <feature>/plan.md, <feature>/contracts/` | **user** | always (required) |
| 8 | `/speckit-analyze` (rule 16: critical/high findings block, medium/low are listed; a conflict with the constitution is always critical) | **user** | always, after gate 3 |
| 9 | **Branch and hand over** (below) | you | always |

Gate 4, the drift report (`/egm:egm-drift-report <feature>/`), is not part of this command: it is
handed over at handoff, or at release if `drift_report: release` (`references/egm.md`). The gate
parameters above are copied from `references/egm.md`; if they differ, that file wins.

## Between the steps

- **No separate approval is needed between steps:** each command step already waits for the user.
  The only approval is before committing the documents (step 9).
- **Always stop for the user** (rule 17): a question only the user can answer (the constitution's
  principles, the brainstorm, a resolve choice), the spec is silent on a product question, a finding
  whose fix changes what the feature means, or any push, PR or GitHub post.
- **Record as you go** in `<feature>/progress.md` (create it from
  `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/progress.md` if absent): the **EGM** line after each
  gate and the **Analyze** line after step 8, so a later `/crew:retake` shows what is done.

## Step 9: branch and hand over

1. **Branch** (rule 18): work for phase 1 goes on the `branches.phase` name (default
   `phase/<NNN-feature>-p1-<slug>`) from the latest `<main_branch>`. Spec Kit may already have created a feature branch at
   step 2: if its name differs, say so and ask once which to use. Creating a local branch is fine;
   pushing is a hard stop.
2. **Commit the documents** (`spec.md`, `plan.md`, `tasks.md`, `progress.md` and what Spec Kit wrote
   next to them) as one commit: `<NNN-feature>: spec, plan and tasks`. Ask the user's OK first
   (under `autonomy: auto`, commit).
3. **Report in at most 10 lines**: the feature folder, the branch, the phase 1 goal (also on the
   **Goal** line of `progress.md`), which gates ran / were skipped, the analyze result, the task
   routing proposal (how many `dev`, `dev-light`, `dev-tests`, lead-only), and the **Run** line:
   `/speckit-implement <first task>`.
4. **Stop.** Implementation starts only when the user runs `/speckit-implement` (rule 1 still asks
   before each phase under `gated`).
