When running `/speckit-implement` (or implementing any `tasks.md` task), always follow the
`lead-dev-qa:workflow` skill (settings in `.claude/workflow.yaml`): foundational tasks stay with the
lead, `[light]` tasks go to the `dev-light` agent, `[tests]` tasks to `dev-tests` and other agent
tasks to `dev`, every agent task is reviewed by `qa`, ask the user before starting each phase,
commit only after QA PASS and the user's OK, and end a session with the `lead-dev-qa:handoff`
skill. Text after the command (e.g. `/speckit-implement phase 3`) limits the run to those phases
or tasks.
