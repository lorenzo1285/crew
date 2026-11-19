# Agent request templates

Used by the lead (`../SKILL.md`) for every agent request it sends.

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
