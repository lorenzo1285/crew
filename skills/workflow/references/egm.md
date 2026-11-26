# EGM gates

Required document reviews with [EGM](https://github.com/google/elephant-goldfish-model) (the
Elephant-Goldfish Model, a separate plugin). EGM reviews **documents** with fresh-context reviewer
agents; `qa` reviews **code** against those documents. They complement each other.

**You run every gate yourself; the user types no EGM command.** EGM's slash skills are marked
user-only (`disable-model-invocation: true`), so you cannot call them with the Skill tool. Instead
you run them by hand from their files, which is how `/crew:feature` gives the user one command:
- **Read the installed file, every time.** Open
  `~/.claude/plugins/cache/egm/egm/<latest version>/skills/<command>/SKILL.md` (and that plugin's
  `docs/claude.md`, which the skill tells you to read first) and carry out its steps exactly as
  written. Never work from memory: EGM updates change them.
- **Reviews:** launch the reviewers the file names as fresh-context agents (`egm:egm-synthesizer`
  coordinating them; the table's "Reviewers", "Standards" and "GoldfishContext" columns are its
  inputs), then show the user the findings and apply the approved fixes yourself.
- **Interactive steps** (`brainstorm`, `draft`, `resolve`): the skill's questions are put to the user
  in this conversation, one at a time; you write the files from the answers.
- **Only stop** when the EGM plugin or the command's file cannot be found or opened: say what is
  missing and how to install it (`setup` R14). Do not fall back to asking the user to type a
  command. EGM is part of the workflow, not an option: **gates 2, 2b, 3 and 4 always run**, and gate 1 runs
for every feature that needs a design. You skip a gate only when the user says so for that feature
(recorded ⏭ with the reason), never because of the config.

## Config (`egm:` in `.claude/workflow.yaml`)

```yaml
egm:
  design_before_specify: ask   # ask | always  (gate 1)
  drift_report: handoff        # handoff | release  (gate 4; handoff also covers release)
```

The block tunes only when gate 1 and gate 4 run; there is no key that turns a gate off. An older
config that has `review_spec`, `review_tasks` or a `never` value: ignore `review_spec` and
`review_tasks` (those gates run), and read `never` as `ask`. A config with no `egm:` block uses the
values above. If `/plugin` does not list `egm` as enabled, **stop**: tell the user to install it
(`setup` requirement R14) and do not go on without the gates.

## The gates

| Gate | When it runs | Command you run (by hand from its file) | Reviewers / standard |
|---|---|---|---|
| **1. Design** | Before `/speckit-specify` of a new feature. `ask`: only when it has real design decisions (several viable approaches, unclear requirements); `always`: every feature | `/egm:egm-brainstorm <idea>` → `/egm:egm-draft` → `/egm:egm-review <draft path>` → `/egm:egm-resolve` | full `egm-review` (5 phases: zoom out, comprehension, design critique, zoom out, implementation readiness) |
| **2. Spec review** | After `/speckit-specify` (and `/speckit-clarify` if run), before `/speckit-plan` | `/egm:egm-review-loop` with TargetFile `<feature>/spec.md`, SemanticTarget `full file`, Reviewers `zoom_out, comprehension`, Standards `zoom_out: zoom-out-standard, comprehension: feature-spec-standard`, GoldfishContext `<constitution>, <src_dir>` | catches YAGNI, reinvented code, undefined terms before the plan exists |
| **2b. Plan review** | After `/speckit-plan`, before `/speckit-tasks` | `/egm:egm-review-loop` with TargetFile `<feature>/plan.md`, SemanticTarget `full file`, Reviewers `implementation_readiness, codebase_details`, Standards `implementation_readiness: implementation-readiness-standard`, GoldfishContext `<feature>/spec.md, <constitution>, <src_dir>` | catches a plan that cannot be built as written, or that rebuilds what the code already has, before the tasks are written from it. EGM's own review-loop recommends exactly these reviewers for implementation plans; `codebase_details` has no standard of its own here (unconfirmed whether the loop needs one: check the first run) |
| **3. Tasks review** | After `/speckit-tasks`, before the first phase's rule 1 ask | `/egm:egm-review-loop` with TargetFile `<feature>/tasks.md`, SemanticTarget `full file`, Reviewers `implementation_readiness`, Standards `implementation_readiness: implementation-readiness-standard`, GoldfishContext `<feature>/spec.md, <feature>/plan.md, <feature>/contracts/` | flags tasks that leave a design decision to the implementer — the cause of most "Decisions needed" stops in `dev-tests` |
| **4. Drift** | `release`: before the feature branch is merged to `<main_branch>` / tagged; `handoff`: also at every session handoff, only if the documents or `<src_dir>` changed since the hash on the **EGM** line (`handoff` skill, step 5) | `/egm:egm-drift-report <feature>/` + "Check only spec.md, plan.md, data-model.md and contracts/ against the code in `<src_dir>`. Skip tasks.md, progress.md and agent-reports/. Write the report to `<feature>/drift/<date>_DRIFT_REPORT.md`." | lists where the spec, plan or contracts no longer match the code; the user decides which side to change (code intentional → update the document; design violated → a task) |

Gate 1's approved `design_draft.md` is the description given to `/speckit-specify`. EGM has no
task breakdown; Spec Kit still writes `plan.md` and `tasks.md`.

## Order with `/speckit-analyze`

Gate 3 can change `tasks.md`, so `/speckit-analyze` (workflow rule 16) runs **after** gate 3, never
before it.

## After a gate

- The user applies (or rejects) the findings in EGM's own resolve step. If a finding changes the
  spec, plan or tasks, it is written there, never only in chat (rule 10: the spec decides).
- Record the gate in `progress.md` "Start here", line **EGM**:
  `EGM: design ✅ (2026-11-20) · spec ✅ · plan ✅ · tasks ⏳ · drift —` (✅ done, ⏳ due, — off/not yet,
  ⏭ skipped by the user with the reason).
- A gate re-opens when its document changes substantially (a new user story, a re-run of
  `/speckit-tasks`): mark it ⏳ again and mention it at the next rule 1 ask.

## Cost

Each EGM review starts several reviewer agents in fresh context, and gates 2 and 3 run on every
feature. That cost is accepted: a document finding fixed before the plan or the first task is far
cheaper than the same finding in code. For a small feature the user may skip a single gate
(⏭ with the reason); the config cannot.
