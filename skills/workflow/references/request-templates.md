# Agent request templates

Used by the lead (`../SKILL.md`) for every agent request it sends.

## Request template — dev / dev-light / dev-tests

```
Task: <TASK_ID> — <task text from tasks.md>
Feature folder: <feature>
Phase goal: <one line from the phase heading in tasks.md: why this task exists>
Base: <commit>   (lead's local HEAD; the agent detaches here first)
Requirements: <FR-xxx, SC-xxx, User Story N scenarios k..m> (read them in spec.md)
Design refs: <research.md Rn, data-model.md §x, contracts/... section>   (dev-light does not read contracts/ on its own: if a file it touches is contract-governed, name the contract file here)
Files to create/change: <paths>
Example / mapping to follow: <path or table>   (required for dev-light)
Tests: <test file path(s)>; must fail before the change, pass after
Tests to run: <full suite | impacted files: new tests + existing files that import the changed modules + impacted_test_map entries>   (rule 15; omit when test_scope is full)
       (dev-tests: must fail today for the right reason; name the existing tests to copy)
Out of scope: <anything nearby it must not touch>
[Issue: #N — agent brief in the issue; bug fixes follow the diagnosing-bugs skill]
[Re-work round: previous QA report at <feature>/agent-reports/<TASK_ID>-qa[-rN].md — fix only its findings; dispute one you believe is wrong]
[User decisions: <the answers to the agent's "Decisions needed" or "Disputed" items, one per line; they override the agent's earlier choice>]
```

## Request template — qa

```
Task: <TASK_ID> — <task text>
Feature folder: <feature>
Phase goal: <same line as in the dev request>
Worktree: <path>  Branch: <branch>  Base: <commit the dev agent detached to>
Dev report: <worktree>/<feature>/agent-reports/<TASK_ID>-dev[-rN].md
Requirements to verify: <FR/SC/scenarios>
Known issues: <open GitHub issues, "#N title" one per line, from the lead's `gh issue list`; "none" if the project has no issues>
Scope: review the diff from `Base` to your worktree snapshot only (agents/qa.md "Scope fence"); nothing outside it unless a changed line calls it
Tests to run: <full suite | the impacted files from the dev request, plus anything the diff touches that they miss>   (rule 15; omit when test_scope is full)
[Re-review round: previous QA report at <feature>/agent-reports/<TASK_ID>-qa[-rN].md]
[User decisions: <the answers that settle "Disputed" items, one per line>]
```

Every request names its inputs explicitly — no "look around and decide".
