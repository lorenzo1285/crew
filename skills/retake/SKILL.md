---
name: retake
description: "Start or resume a crew session: read progress.md, rules and specs, list pending tasks, propose the next. Read-only. Use for 'retake', 'where were we'. Not for mid-task questions."
metadata:
  author: lorenzo1285
  tags: [workflow, session-start, spec-kit]
---

# Retake

Orient the lead session before any work. This skill only reads and reports: it does not edit
files, commit, dispatch agents or start a task. The user approves the next step (`workflow` rule 1),
unless `autonomy: auto` (step 8).
Optional argument: a feature folder (`003-deployment`) or a task ID; without it, use the active
feature the project's `CLAUDE.md` points to.

Run the steps in order. Independent reads go in one parallel batch.

1. **Project config.** Read `.claude/workflow.yaml` (test commands, `main_branch`, `specs_dir`,
   `constitution`, `known_facts`) and the project `CLAUDE.md` (branching rules, overrides of
   workflow rules, "Current Work", which feature is active). A project override in `CLAUDE.md`
   beats the plugin text.
2. **Progress.** Read `<feature>/progress.md`: **Start here** (Run, In flight, Next, Decisions,
   Pending user approval) and the Done table. Then check it against the repo, because the file
   can lag: `git status -sb`, `git log --oneline -8`, `git worktree list`, and `ListAgents` for
   agents still running. Anything in the repo that `progress.md` does not say (uncommitted files,
   an agent worktree, a commit not in Done) is reported as a mismatch.
3. **Graphify.** If `graphify-out/` exists, read `graphify-out/GRAPH_REPORT.md` (and
   `graphify-out/wiki/index.md` if present) before opening any source file. If the report is
   older than the latest commit, say so and run `graphify update .` only if the user's
   `CLAUDE.md` asks for it at this point.
4. **Workflow.** Load the `workflow` skill of this plugin (routing, worktree base, QA loop,
   commit gate) so the routing in step 7 follows it, not memory.
5. **Constitution.** Read the file named by `constitution:` in the config, in full. Cite
   principle numbers when a pending task touches one.
6. **Specs.** In `<feature>`: `spec.md`, `plan.md`, `tasks.md`, plus `data-model.md`,
   `contracts/` and `research.md` when the next task cites them. Where a feature has no
   `spec.md` (tasks moved in without one), say so: the task text is then the only spec.
   Read the memory index (`MEMORY.md`) entries for this project's handoff, feedback and
   working-norm notes; they are background, so verify any file or flag they name still exists.
7. **Pending tasks.** From `tasks.md` list every unchecked task, each with one line:
   - **state**: in flight (agent running or worktree present), ready, waiting on another task,
     waiting on the user (`[user]` tag, approval, a decision), or needs a live deploy/other
     external event;
   - **routing** under rule 3 (`dev`, `dev-light`, `dev-tests`, lead-only, user action);
   - **EGM gates** (required): read the **EGM** line of `progress.md`
     and list any gate that is due (⏳) before the next task, with the command for the user
     (`workflow` rule 14, `references/egm.md`). An older `progress.md` may have no EGM line: then
     treat every gate as due (⏳), say the line was missing, and add it at the
     next commit gate. The user can mark a gate ⏭ with a reason. If `<feature>/drift/` holds a
     drift report newer than the last commit that settled it, list its open findings (workflow
     rule 14, `handoff` step 5);
   - **Analyze**: read the **Analyze** line of `progress.md` (an older file may not have it: treat
     that as "never run"). If the hash there differs from
     `git log -1 --format=%h -- <feature>/spec.md <feature>/plan.md <feature>/tasks.md`, say
     `/speckit-analyze` is due before the next phase's first dispatch (`workflow` rule 16);
   - **goal check**: does it belong to this feature's goal, or is it another feature's work
     (tasks the user said to leave out stay out). Say when `progress.md` "Next", `tasks.md` and
     the user's last instructions disagree, and which you trust and why.
8. **Report and stop.** One short message, no more than ~25 lines:
   - where the work stopped (last commit, branch, what is in flight);
   - mismatches found in step 2;
   - the pending list from step 7, in the order to do them;
   - the proposed next task with its routing and base commit, as the rule 1 ask, and the one
     question the user must answer if there is one (with a recommendation).
   - at a phase start (the previous phase's PR is merged, the next phase has no tasks done), the
     open GitHub issues (`gh issue list --state open`, read-only) with a recommendation of which fit
     the phase goal, for `/crew:intake` before its `tasks.md` is frozen (`workflow` rule 12).
   Then wait for the user. Do not dispatch, edit, commit or push. **Under `autonomy: auto`**
   (`workflow` rule 17) the proposed next task is the one-line plan of rule 1: after the report,
   go on with it instead of waiting, unless a hard stop applies. Starting a new phase and its PR
   still wait for the user.
