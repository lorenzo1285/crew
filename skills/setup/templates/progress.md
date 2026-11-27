# Progress: <NNN-feature>

**Last updated**: <YYYY-MM-DD> · **Branch**: `phase/<NNN-feature>-p<N>-<slug>` (workflow rule 18) · Older "start here" notes live in git history
(`git log -p -- <specs_dir>/<NNN-feature>/progress.md`).

## Start here

**Run:** `/speckit-implement <next task>` · **Follow:** `crew:workflow` skill (settings in `.claude/workflow.yaml`)
**Goal (phase <N>):** <the phase goal from tasks.md: Goal · Covers FR/SC · Done when> (workflow rule 1)
**In flight:** none.
**EGM:** design — · spec — · plan — · tasks — · drift — (✅ done, ⏳ due, ⏭ skipped by the user with the reason; drift is `✅ (<hash of the last commit touching the design docs or src>)`, see the `handoff` skill)
**Analyze:** — (last `/speckit-analyze`: `phase <N> ✅ (<short hash of the last commit touching spec.md, plan.md or tasks.md>)`; rule 16)
**Suite now:** <N passed, M skipped> (`<test_command>`, ~<time>).
**Next:** <T0xx → T0yy → …>
**Decisions (user, <date>):** <one line per decision made during a task, with where it was written in the spec>

## Done

| Step | Result | Commit |
|---|---|---|
| <TASK_ID>: <what changed> | <agent → QA rounds; files> | this commit |
