---
name: feature
description: "Run the whole pre-implementation sequence for a new feature in one command, executing every Spec Kit and EGM step itself (the user types none): constitution check, EGM design gate (when needed), /speckit-specify, clarify, EGM spec review, plan, EGM plan review, tasks, EGM tasks review, analyze, then hand over to /speckit-implement. Use for 'new feature', 'start feature <idea>'."
metadata:
  author: lorenzo1285
  tags: [spec-kit, egm, workflow]
---

# Feature: from an idea to a ready `tasks.md`

You are the **lead**. This skill runs the steps between "I have an idea" and "`/speckit-implement`"
in order, so the user does not have to remember them or type any of them. **You execute every
Spec Kit and EGM command yourself**, in this conversation: the user only answers your questions.
It builds no code and dispatches no dev agent (the EGM reviewers are launched as subagents).
Argument: the feature idea (one or two sentences, or a path to an approved `design_draft.md`).

Read `.claude/workflow.yaml` first (`egm:`, `autonomy`, `specs_dir`, `main_branch`, `constitution`).
If it is missing, run the `setup` skill of this plugin. EGM is required: if `/plugin` does not list
`egm` as enabled, stop and tell the user to install it (`setup` R14) before step 1.

## How you run a command

- **Spec Kit** (`/speckit-*`): call it as a skill if the Skill tool allows; otherwise read the
  project's file (`.claude/skills/speckit-<name>/SKILL.md`, or `.claude/commands/`) and follow it.
- **EGM** (`/egm:*`): the skills are user-only, so the Skill tool will refuse them. Read the
  installed file, `~/.claude/plugins/cache/egm/egm/<latest version>/skills/<command>/SKILL.md`, and
  that plugin's `docs/claude.md`, and carry out its steps exactly. Launch its reviewers as
  fresh-context subagents (`egm:egm-synthesizer` and the reviewers named in the table). Read the
  current file every time; never work from memory.
- **Questions** a command asks go to the user one at a time, in this conversation (rule 1). You
  write the files from the answers.
- **You never ask the user to type a command.** Stop only when a plugin or a command file is missing,
  and say what and how to install it.

## Resume, never repeat

Before step 0, look at what already exists: the feature folder under `<specs_dir>`, which of
`spec.md`, `plan.md`, `tasks.md` are there, and the **EGM** and **Analyze** lines of its
`progress.md`. Start at the first step not done, say where you are starting and why, and never redo
a finished step unless its document changed substantially (`egm.md` re-open rule).

## The steps

| # | Step | Who runs it | Runs when |
|---|---|---|---|
| 0 | **Constitution**: read the file the config names (`constitution:`, usually `.specify/memory/constitution.md`). Missing, or still the unfilled Spec Kit template (placeholders like `[PRINCIPLE_1_NAME]`) → `/speckit-constitution`. Otherwise say in one line which principles will bind this feature (test integrity, documentation, performance, configuration, anything project-specific) | you (rule 16); the **principles are the user's decisions**: ask one question at a time with an example, never invent them | always; skip the writing only when the file is already filled in |
| 1 | **EGM gate 1, design**: `/egm:egm-brainstorm <idea>` → `/egm:egm-draft` → `/egm:egm-review design_draft.md` → `/egm:egm-resolve` | you, by hand from the four EGM files in turn; the user answers the questions in the conversation | `design_before_specify`: `always`; `ask` (default) = when the idea has several viable approaches or unclear requirements, and you ask the user; for a small, clear feature the user may skip it (⏭ with the reason) |
| 2 | `/speckit-specify <idea or approved design_draft.md>` → `spec.md` | you (rule 16) | always |
| 3 | `/speckit-clarify` | you | the spec has open questions or `[NEEDS CLARIFICATION]` markers; otherwise skip and say so |
| 4 | **EGM gate 2, spec review**: `/egm:egm-review-loop` with TargetFile `<feature>/spec.md`, SemanticTarget `full file`, Reviewers `zoom_out, comprehension`, Standards `zoom_out: zoom-out-standard, comprehension: feature-spec-standard`, GoldfishContext `<constitution>, <src_dir>` | you, launching those reviewers through `egm:egm-synthesizer` (rule 14) | always (required) |
| 5 | `/speckit-plan` → `plan.md`, `research.md`, `data-model.md`, `contracts/`; then check the plan against the constitution (Spec Kit's "Constitution Check"): a violation is fixed in the plan or, if it is deliberate, recorded with its reason, never ignored | you | always |
| 5b | **EGM gate 2b, plan review**: `/egm:egm-review-loop` with TargetFile `<feature>/plan.md`, SemanticTarget `full file`, Reviewers `implementation_readiness, codebase_details`, Standards `implementation_readiness: implementation-readiness-standard`, GoldfishContext `<feature>/spec.md, <constitution>, <src_dir>` | you, launching those reviewers through `egm:egm-synthesizer` (rule 14) | always (required) |
| 6 | `/speckit-tasks` → `tasks.md`, then propose the `[light]` / `[tests]` tags (rule 3) and keep Spec Kit's `[P]` marks (rule 4). **Give every phase its goal** (rule 1): under each phase heading write **Goal**, **Covers** (FR / SC) and **Done when**. A user-story phase copies them from its story in `spec.md`; a setup / foundational phase gets a proposed goal that the user approves. A story with no phase, or a task that serves no story, is a finding to fix in `tasks.md` | you | always |
| 7 | **EGM gate 3, tasks review**: `/egm:egm-review-loop` with TargetFile `<feature>/tasks.md`, SemanticTarget `full file`, Reviewers `implementation_readiness`, Standards `implementation_readiness: implementation-readiness-standard`, GoldfishContext `<feature>/spec.md, <feature>/plan.md, <feature>/contracts/` | you, launching those reviewers through `egm:egm-synthesizer` (rule 14) | always (required) |
| 8 | `/speckit-analyze` (rule 16: critical/high findings block, medium/low are listed; a conflict with the constitution is always critical) | you | always, after gate 3 |
| 9 | **Branch and hand over** (below) | you | always |

Gate 4, the drift report (`/egm:egm-drift-report <feature>/`), is not part of this command: the
lead runs it at handoff, or at release if `drift_report: release` (`references/egm.md`). The gate
parameters above are copied from `references/egm.md`; if they differ, that file wins.

Spec Kit and EGM commands: follow `workflow` rules 14 and 16 and "How you run a command" above.

## Between the steps

- **Show, then continue.** After each step say in one line what it produced and what comes next.
  Under `autonomy: gated` (default) ask the user's OK before each step from 5 on; before that the
  user is already driving. Under `autonomy: auto` go on without asking.
- **Always stop for the user, in both modes** (rule 17): a question only the user can answer (the
  constitution's principles, the design brainstorm, a resolve choice), the spec is silent on a
  product question, a finding whose fix changes what the feature means, or any push, PR or GitHub
  post. One question at a time, with where it
  comes from, what the answer changes, a small example, then the options (rule 1).
- **Findings go into the files.** A review or analyze finding that changes `spec.md`, `plan.md` or
  `tasks.md` is written there by you, never only in chat (rule 10). A gate that was skipped is
  recorded ⏭ with the reason.
- **Record as you go** in `<feature>/progress.md` (create it from
  `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/progress.md` if absent): the **EGM** line after each
  gate and the **Analyze** line after step 8, so a later `/crew:retake` shows what is done.

## Step 9: branch and hand over

1. **Branch** (rule 18): work for phase 1 goes on `<NNN-feature>/phase-1` (or the project's own
   naming) from the latest `<main_branch>`. Spec Kit may already have created a feature branch at
   step 2: if its name differs, say so and ask once which to use. Creating a local branch is fine;
   pushing is a hard stop.
2. **Commit the documents** (`spec.md`, `plan.md`, `tasks.md`, `progress.md` and what Spec Kit wrote
   next to them) as one commit: `<NNN-feature>: spec, plan and tasks`. Under `gated` get the user's
   OK first; under `auto` commit.
3. **Report in at most 10 lines**: the feature folder, the branch, the phase 1 goal (also on the
   **Goal** line of `progress.md`), which gates ran / were skipped,
   the analyze result, the task routing proposal (how many `dev`, `dev-light`, `dev-tests`, lead-only),
   and the **Run** line: `/speckit-implement <first task>`.
4. **Stop.** Implementation starts only when the user runs `/speckit-implement` (rule 1 still asks
   before each phase under `gated`).
