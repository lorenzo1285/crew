---
name: handoff
description: "End a crew session: commit tracked work, update progress.md and memory, remove agent worktrees, push, then hand off. Use for 'wrap up', 'handoff', 'save, commit, push and clear'."
metadata:
  author: lorenzo1285
  tags: [workflow, handoff, git]
---

# Session handoff

The user's request to end the session is the OK to commit and push. Run these steps in order
without asking again. Read `.claude/workflow.yaml` for `<test_command>` and `<main_branch>`.

1. **Save.** Commit any tracked work still uncommitted, in the normal commit format
   (`<TASK_ID>: <what changed>`). Git-ignored local files (notebooks, data extracts, scratch
   files) are not committed: say they stay on disk only.
2. **progress.md.** "Start here" in `<feature>/progress.md` must match the code: **Run**
   (`/speckit-implement <next task>`), **Suite now**, **Next**, **In flight**, **Last updated**.
   Replace `this commit` in earlier Done rows with their hash. If anything is stale, update it
   and commit.
3. **Memory.** Update the project memory (where work stopped, what comes next) and its index
   line. Save any new user preference from the session as a feedback memory, with the reason.
4. **Clean.** `git worktree list` must show only the main tree: remove any agent worktree and its
   branch (`git worktree remove --force <path>`, `git branch -D <branch>`), then `git worktree prune`.
   `git status` is clean.
5. **Graphify.** If the project has a `graphify-out/` knowledge graph (its `CLAUDE.md` says so),
   run `graphify update .` against the final commit before pushing. Each commit gate in `workflow`
   rule 7 already ran it per task; this catches anything committed outside that gate (e.g. a
   lead-only task, or step 2's `progress.md` commit). The next session is required to read
   `graphify-out/GRAPH_REPORT.md` before it searches any source file, so it must describe the code
   as it stands at handoff, not as of the last task. A project with no `graphify-out/` skips this.
   **EGM drift** (gate 4, required). If `egm: drift_report` is `handoff` (the default; with
   `release` do this at release instead), run this after steps 1–4 so the tree is committed and clean (work half done is not drift):
   - **Only if something changed.** Compute
     `git log -1 --format=%h -- <feature>/spec.md <feature>/plan.md <feature>/data-model.md <feature>/contracts/ <src_dir>`
     and compare it with the hash on the **drift** part of the **EGM** line of `progress.md`. Same
     hash = skip, and say so.
   - **Otherwise run it yourself** (the skill is user-only, so follow the installed
     `egm-drift-report` SKILL.md by hand, as in `references/egm.md`), narrowed to the design
     documents: `/egm:egm-drift-report <feature>/` with the instruction "Check only spec.md, plan.md,
     data-model.md and contracts/ against the code in <src_dir>. Skip tasks.md, progress.md and
     agent-reports/. Write the report to <feature>/drift/<date>_DRIFT_REPORT.md." The user types
     nothing.
   - **After it runs**, if the report landed elsewhere move it to `<feature>/drift/`; record
     `drift ✅ (<hash>)` on the **EGM** line (⏭ with the reason if the user skips); commit the report
     and the `progress.md` change with the other handoff changes. List each finding for the user:
     the code change was intentional → update the document; the design was violated → make it a
     task (rule 10, and rule 17 stop 1 when the fix changes what the feature means).
   - It reads every document and the code each run, so the changed-only check keeps it cheap.
6. **Push.** `git push origin <feature branch>` (never `<main_branch>` directly). Check that
   `git status -sb` no longer shows `ahead N`.
7. **Report.** List the commits pushed, what stays local only, and the command for the next
   session: `/crew:retake` (reads `progress.md`, the graph, specs and constitution and
   proposes the next task), then `/speckit-implement <next task>`.
8. **Continue or clear.** Ask the user which one they want (one question):
   - **Continue in a fresh session** (needs the `claude-handoff` skill). That skill sets
     `disable-model-invocation`, so you cannot run it: write the line out for the user to type, e.g.
     `/claude-handoff continue <feature> at <next task>: read progress.md Start here, tasks.md and
     .claude/workflow.yaml; suggested skills: crew:retake, crew:workflow, speckit-implement <next task>`.
     The skill writes a summary that points to those files (not repeating them) and starts a
     background session (`claude agents` to open it), which asks the user before the next phase like
     every lead session. Then the user `/clear`s this one.
   - **Just clear**: ask the user to type `/clear` (you cannot clear the conversation yourself); the
     next session starts with the **Run** line of `progress.md`.

   If `claude-handoff` is not installed, offer only "just clear" and mention
   `npx skills add mattpocock/skills -g -s claude-handoff`.
