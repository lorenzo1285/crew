# EGM gates

Optional document reviews with [EGM](https://github.com/google/elephant-goldfish-model) (the
Elephant-Goldfish Model, a separate plugin). EGM reviews **documents** with fresh-context reviewer
agents; `qa` reviews **code** against those documents. They complement each other.

**You run the review gates yourself.** EGM's slash skills are user-only
(`disable-model-invocation: true`), but its reviewers are agents you can launch: use
`egm:egm-synthesizer` to coordinate the reviewers a gate names (the table's "Reviewers", "Standards"
and "GoldfishContext" columns are its inputs), then show the user the findings. Where you cannot
(the interactive steps, `brainstorm` and `resolve`, or the agents are not available), stop, tell the
user why the gate is here, and write out the exact command (the table's third column) for them to
type. You never skip a gate the config turns on without the user saying so.

## Config (`egm:` in `.claude/workflow.yaml`)

```yaml
egm:
  design_before_specify: ask   # ask | always | never
  review_spec: true            # gate 2
  review_tasks: true           # gate 3
  drift_report: handoff        # never | handoff | release (handoff also covers release)
```

No `egm:` block (or `egm: false`) = no gates; the workflow runs as without EGM. If the block is
there but `/plugin` does not list `egm` as enabled, say so once and continue without the gates.

## The gates

| Gate | When you stop | Command you write out for the user | Reviewers / standard |
|---|---|---|---|
| **1. Design** | Before `/speckit-specify` of a new feature. `ask`: only when it has real design decisions (several viable approaches, unclear requirements); `always`: every feature | `/egm:egm-brainstorm <idea>` → `/egm:egm-draft` → `/egm:egm-review <draft path>` → `/egm:egm-resolve` | full `egm-review` (5 phases: zoom out, comprehension, design critique, zoom out, implementation readiness) |
| **2. Spec review** | After `/speckit-specify` (and `/speckit-clarify` if run), before `/speckit-plan` | `/egm:egm-review-loop` with TargetFile `<feature>/spec.md`, SemanticTarget `full file`, Reviewers `zoom_out, comprehension`, Standards `zoom_out: zoom-out-standard, comprehension: feature-spec-standard`, GoldfishContext `<constitution>, <src_dir>` | catches YAGNI, reinvented code, undefined terms before the plan exists |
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
  `EGM: design ✅ (2026-11-20) · spec ✅ · tasks ⏳ · drift —` (✅ done, ⏳ due, — off/not yet,
  ⏭ skipped by the user with the reason).
- A gate re-opens when its document changes substantially (a new user story, a re-run of
  `/speckit-tasks`): mark it ⏳ again and mention it at the next rule 1 ask.

## Cost

Each EGM review starts several reviewer agents in fresh context. Gates 2 and 3 on every feature
add up; turn them off one by one in the config for small features or projects.
