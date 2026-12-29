# crew — a supervised factory for Spec Kit

A Claude Code plugin for implementing a [Spec Kit](https://github.com/github/spec-kit) `tasks.md`
with a small team of subagents, test-first, with an independent QA review on every task and nothing
committed without your OK. Agents produce; the lead session and you keep the gates.

Formerly `lead-dev-qa` (renamed in v1.0.0, see [Upgrading from lead-dev-qa](#upgrading-from-lead-dev-qa)).

- [What it does](#what-it-does)
- [How it works](#how-it-works)
- [Requirements](#requirements)
- [Install on a new laptop](#install-on-a-new-laptop)
- [Set up a project](#set-up-a-project)
- [From GitHub issues to Spec Kit](#from-github-issues-to-spec-kit-optional)
- [Daily use](#daily-use)
- [Configuration](#configuration-claudeworkflowyaml)
- [What's inside](#whats-inside)
- [Customizing and updating](#customizing-and-updating)
- [Troubleshooting](#troubleshooting)
- [References](#references)

## What it does

| Role | Model | Job |
|---|---|---|
| **lead** | your main session | routes each task, asks you before each phase, answers agents' questions from the spec, merges, runs the suite, commits |
| **dev** | Opus, high effort | implements design-heavy tasks test-first (TDD) |
| **dev-light** | Sonnet | mechanical `[light]` tasks from an example or mapping (config files, docs, simple test rewrites) |
| **dev-tests** | Sonnet | writes the failing tests for `[tests]` tasks; a hook lets it write only under the tests folder |
| **qa** | Opus, medium effort | reviews every agent task: bugs, spec requirements, constitution, test quality, full suite; can't edit |

Six skills:

| Skill | When |
|---|---|
| `/crew:setup` | once per project: requirements checklist, `.claude/workflow.yaml`, `CLAUDE.md` line, `progress.md` |
| `/crew:feature <idea>` | a new feature, from the idea to a ready `tasks.md`: the constitution check, the EGM design gate (when the feature needs one), specify, clarify, EGM spec review, plan, tasks, EGM tasks review and analyze, walked in order: the lead hands you each Spec Kit / EGM command (user-only, so you run it) with its parameters filled in, checks the result and does the rest itself; it resumes where it stopped and ends at the `/speckit-implement` line |
| `/crew:workflow` | the rules the lead follows during `/speckit-implement` (loaded automatically via the `CLAUDE.md` line) |
| `/crew:intake #N` | turn an issue that `/triage` marked ready into Spec Kit work (tasks or a new spec) |
| `/crew:retake` | start of a session or after a break: reads `progress.md`, the graphify report, the workflow rules, the constitution and the feature's specs, checks what is in flight, then lists the pending tasks and proposes the next one (read-only, dispatches nothing) |
| `/crew:handoff` | end of session: commit, `progress.md`, memory, clean worktrees, push, then you continue in a fresh background session (`/claude-handoff …`, line written out by the lead) or `/clear` |

## How it works

```mermaid
flowchart TD
    A([Task from tasks.md]) --> B{Foundational, needs decisions<br/>in conversation, or trivial?}
    B -- yes --> L[Lead does it itself<br/>trivial: only if you agree]
    B -- no --> C[Lead proposes which agent<br/>gets which task]
    C --> D{You approve?}
    D -- no --> X([Stop / re-plan])
    D -- yes --> W[Agent worktree from<br/>Base = lead's HEAD]
    W --> R{Task tag}
    R -- "[light]" --> DL[dev-light]
    R -- "[tests]" --> DT[dev-tests]
    R -- other --> DV[dev]
    DL --> REP[Report on disk<br/>agent-reports/TASK-dev.md]
    DT --> REP
    DV --> REP
    REP --> DN{Decisions needed?}
    DN -- "spec answers it" --> REP
    DN -- "spec is silent" --> U[Lead asks you, writes<br/>the answer into the spec]
    U --> REP
    DN -- none --> QA[qa review]
    QA --> V{Verdict}
    V -- "FAIL critical/major" --> FX[Same agent fixes the findings<br/>max 3 rounds, then you decide]
    FX --> QA
    V -- "PASS + minors" --> MF[Same agent fixes minors once,<br/>qa re-checks once]
    MF --> G
    V -- PASS --> G[Commit gate: lead merges,<br/>runs the suite, updates progress.md]
    G --> OK{Your OK?}
    OK -- yes --> CM[Lead commits, removes the worktree]
    CM --> N([Next task])
```

Key ideas:

1. **Ask first, commit last.** The lead tells you the routing before each phase and asks for your
   OK before every commit. The QA fix loop in between runs without interrupting you.
2. **One task, one worktree, explicit base.** Every agent request carries `Base: <commit>`; the
   agent detaches there first (Claude Code may create worktrees from `origin/main`, not your branch).
   QA checks the base and that the diff touches only the task's files.
3. **Tests before code.** "Write failing tests" is its own `[tests]` task done by `dev-tests`, which
   must show each test fails *for the right reason*. Behavior the spec doesn't state goes back to you
   as "Decisions needed" instead of being silently pinned.
4. **QA is independent.** `qa` didn't write the code, can't edit files, runs the whole suite itself,
   and checks each requirement has a test that would fail without it. A dev agent that thinks a finding is wrong
   disputes it with evidence, and the spec or you decide; the lead never substitutes its own fix.
5. **The spec decides first.** Before asking you anything, the lead looks in `spec.md`, `tasks.md`,
   contracts, data model, research and the constitution. New answers are written back into the spec
   so they're never asked twice.
6. **Everything on disk.** Dev and QA reports live in `<feature>/agent-reports/`; `progress.md`
   ("Start here" + a Done table) is updated in the same commit as each task, so a new session knows
   exactly where to continue.
7. **Guards, not promises.** Plugin hooks block agents from `git commit/push/reset --hard/rebase/
   merge/tag/branch -D` and from discarding uncommitted work (`git clean -f`, `git checkout .`,
   `git restore .`), with any git options in front, and block `dev-tests` from writing outside
   the tests folder. The lead session is never blocked.

## Requirements

`/crew:setup` checks all of these and tells you what's missing; it doesn't install anything
without asking.

| # | Requirement | Check | Install |
|---|---|---|---|
| R1 | git repo | `git rev-parse --git-dir` | `git init -b main` |
| R2 | bash (hooks) | `bash --version` | Windows: [Git for Windows](https://git-scm.com/download/win) |
| R3 | uv | `uv --version` | [uv install](https://docs.astral.sh/uv/getting-started/installation/) |
| R4 | Node.js / npx | `npx --version` | [Node.js LTS](https://nodejs.org/) |
| R5 | Spec Kit CLI | `specify --version` | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` |
| R6 | Spec Kit in the project | `.specify/` + `.claude/skills/speckit-implement/` | `specify init --here --integration claude` |
| R7 | constitution | `.specify/memory/constitution.md` filled in | `/speckit-constitution` |
| R8 | `tdd` skill (dev, dev-tests) | `~/.claude/skills/tdd/SKILL.md` | `npx skills add mattpocock/skills -g -s tdd` |
| R9 | `code-review` skill (qa uses its Standards axis; mattpocock's version) | `~/.claude/skills/code-review/SKILL.md` | `npx skills add mattpocock/skills -g -s code-review` |
| R10 | test runner works | run your `test_command` | project setup |
| R11 | optional: `grilling`, `grill-with-docs`, `domain-modeling`, `diagnosing-bugs`, `claude-handoff`, `triage`, `setup-matt-pocock-skills` | skill list | `npx skills add mattpocock/skills -g -s grilling -s grill-with-docs -s domain-modeling -s diagnosing-bugs -s claude-handoff -s triage -s setup-matt-pocock-skills` |
| R12 | plugin enabled | `/plugin` | see below |
| R13 | optional: [pre-commit](https://pre-commit.com/) | `pre-commit --version` | `uv tool install pre-commit` |

## Install on a new laptop

1. **Claude Code** — install and log in: see the
   [Claude Code quickstart](https://code.claude.com/docs/en/quickstart). Check with `claude --version`.
2. **GitHub access** (this repo is private) — install the [GitHub CLI](https://cli.github.com/) and run
   `gh auth login`, or have git credentials for github.com that can read the repo.
3. **Tools** — install R2–R5 from the table above (bash, uv, Node.js, Spec Kit CLI).
4. **Skills** — `npx skills add mattpocock/skills -g -s tdd -s code-review` (plus the optional ones from R11).
5. **The plugin** — in Claude Code:
   ```
   /plugin marketplace add lorenzo1285/crew
   /plugin install crew@lorenzo-plugins
   ```
   Choose the scope when asked: *user* (every project) or *project*. Restart Claude Code (or run
   `/reload-plugins`) and check that `/crew:setup` appears.

Trying local changes without installing: `claude --plugin-dir /path/to/crew`.

> Don't enable this plugin in a project that already has its own `dev` / `dev-light` / `dev-tests` /
> `qa` agents in `.claude/agents/` — the names overlap and both sets of guards would fire.

## Set up a project

In the project folder:

1. `/crew:setup` — goes through the checklist, then (asking first):
   - writes `.claude/workflow.yaml` (proposes the test command from the project's language),
   - appends the workflow line to `CLAUDE.md` (without it nothing starts the workflow),
   - adds `.claude/worktrees/` to `.gitignore`,
   - optionally adds pre-commit checks (see below),
   - creates `progress.md` in the feature folder once one exists.
2. If Spec Kit isn't in the project yet: `specify init --here --integration claude`, then
   `/speckit-constitution`.
3. Commit `.claude/workflow.yaml` and the `CLAUDE.md` change.

### Optional: pre-commit checks

Fast checks on every `git commit` (seconds): `ruff format` + `ruff check` for Python, broken
YAML/JSON/TOML, files over 500 KB, private keys, merge markers, whitespace. Example: a 200 MB data
extract copied into `tests/fixtures/` by mistake is stopped at commit, where `.gitignore` would not
stop it.

- **No tests in the hook**: the lead already runs the full suite at the commit gate.
- Uses the [pre-commit](https://pre-commit.com/) tool, not Husky: no Node needed, and existing
  `.git/hooks/` keep working.
- Dev agents run `precommit_command` on their changed files before reporting; `qa` runs it on the
  diff (large file / private key / broken config = critical, formatting = minor); the lead never
  commits with `--no-verify`.
- In an existing codebase the first run may reformat many files: setup shows the count and makes it
  a separate commit only if you agree.

## From GitHub issues to Spec Kit (optional)

For projects where other people open issues. Needs the `triage` and `setup-matt-pocock-skills`
skills (R11) and one `/setup-matt-pocock-skills` run (labels + `docs/agents/`).

```
GitHub issue #17
  └─ /triage                    you + Claude classify it, reproduce it, write an agent brief
       │                        → needs-info / wontfix stop here; ready-for-agent / -human go on
  └─ /crew:intake #17    checks it isn't planned already, proposes the route:
       ├─ A. bug in an existing feature → 2 tasks in its tasks.md:
       │       [tests] regression test (fails with #17's symptom) + fix (dev uses diagnosing-bugs)
       └─ B. enhancement / larger bug → /speckit-specify from the brief → plan → tasks
  └─ /speckit-implement T0xx    the normal dev → QA → commit gate
  └─ commit "Fixes #17"         GitHub closes the issue when it reaches the default branch
```

`/triage` decides **what** to do with an issue; `diagnosing-bugs` finds **why** a bug happens;
`intake` decides **where** in Spec Kit the work goes. Labels and issue comments are only changed
after you agree. The opposite direction (tasks → issues) is Spec Kit's `/speckit-taskstoissues`.

## Daily use

```
# start of a session or after a break
/crew:retake                        # where work stopped, due EGM gates, pending tasks, proposed next task

# new feature: one command runs all the lines below in order (`/crew:feature <idea>`);
# the lead walks the steps in order and hands you each command below with its parameters
# filled in (Spec Kit and EGM commands are user-only, so you run them); it checks the result,
# does the rest itself and resumes where it stopped
/crew:feature <idea>
# what it runs, for reference:
/speckit-constitution                      # step 0: only if the constitution is missing or still the template
/egm:egm-brainstorm <idea>                 # EGM gate 1: for features that need a design (design_before_specify), concepts_brief.md
/egm:egm-draft                             #   design_draft.md, section by section
/egm:egm-review design_draft.md            #   fresh-eyes review (5 phases)
/egm:egm-resolve                           #   pick the findings to fix; the approved draft feeds /speckit-specify
/speckit-specify <feature description>     # spec.md
/speckit-clarify                           # optional: tighten the spec
/egm:egm-review-loop                       # EGM gate 2 (required): spec.md, zoom out + comprehension
/speckit-plan                              # plan.md, research.md, data-model.md, contracts/
/egm:egm-review-loop                       # EGM gate 2b (required): plan.md, implementation readiness + codebase details
/speckit-tasks                             # tasks.md, tag tasks [light] / [tests] where it fits
/egm:egm-review-loop                       # EGM gate 3 (required): tasks.md, implementation readiness
/speckit-analyze                           # cross-check spec / plan / tasks once

# build, phase by phase
/speckit-implement <task or phase>         # the lead runs the workflow, e.g. "/speckit-implement T012"
...                                        # per phase: ask -> agents -> qa -> commit gate (your OK)

# end of a session
"save everything, commit, push and clear"  # the lead runs the handoff: fresh session (claude-handoff) or /clear

# release
/egm:egm-drift-report <specs_dir>/<feature>/   # EGM gate 4 (required): spec vs code; at every handoff when the docs or src changed
                                               # (drift_report: handoff, the default), narrowed to spec/plan/data-model/contracts
# then merge the feature branch to main (PR) and tag vX.Y.Z
```

The `/egm:` gates are part of the workflow (the `egm` plugin is required, `setup` R14); the
lead hands you each gate's command with the parameters filled in (`skills/workflow/references/egm.md`).
EGM's and Spec Kit's slash skills are marked user-only, so the lead cannot run them: you run each
one when the lead asks, tell it when it is done, and it checks the result and continues.

Next session: with `claude-handoff` it is already running in the background (`claude agents` to
open it); otherwise start with `/crew:retake`, or open `<feature>/progress.md`, whose
**Run** line is the command to start with.

Typical prompts during a run:

- *"003 has several ways to build it: run EGM gate 1 first? `/egm:egm-brainstorm …`"* → run it, or skip (recorded as ⏭ on the EGM line).
- *"tasks.md is ready; EGM gate 3 is due: `/egm:egm-review-loop` with …"* → run it before phase 1.
- *"T012 is one copy command — do it yourself, no agent?"* → answer yes/no (rule 2, trivial tasks).
- *"dev-tests lists 2 decisions the spec doesn't state: …"* → pick an option; it's written into the spec.
- *"QA PASS, suite 120 passed — commit?"* → OK to commit.

## Configuration (`.claude/workflow.yaml`)

| Key | Meaning | Example |
|---|---|---|
| `test_command` | full suite (lead before every commit; agents before reporting) | `uv run pytest -q` · `npm test` · `go test ./...` |
| `test_command_one` | one file or folder, `{path}` replaced | `uv run pytest {path} -q` |
| `test_scope` | `full` (default) or `impacted`: per task only the impacted tests, the full suite once per phase (rule 15) | `impacted` |
| `full_suite_triggers` | paths whose change runs the full suite even under `impacted` | `[conftest.py, src/config.py]` |
| `impacted_test_map` | source path -> test globs always added to the impacted set | `app.py: [tests/test_app*.py]` |
| `run_prefix` | every tool command goes through it (`""` = none) | `uv run` |
| `add_dependency` | the only way agents add packages | `uv add <package>` |
| `main_branch` | PR target; never pushed to directly | `main` |
| `branches` | `phase`, `task` and `issue` branch name patterns (rule 18); missing = phase branch only | `phase/{feature}-p{phase}-{slug}` |
| `specs_dir` | Spec Kit feature folders | `specs` |
| `constitution` | principles the agents apply and QA checks | `.specify/memory/constitution.md` |
| `tests_dir` | the only folder `dev-tests` may write to (hook-enforced) | `tests` |
| `src_dir` | source folder (dev-tests reads, never writes) | `src` |
| `protected_dirs` | agents never write or delete there | `[data, notebooks, docs]` |
| `precommit_command` | fast checks on changed files, `{files}` replaced; `""` = none | `pre-commit run --files {files}` |
| `max_parallel_agents` | agents at once | `3` |
| `max_fix_rounds` | QA FAIL rounds before the lead stops and asks you | `3` |
| `qa_max_out_of_scope` | most out-of-scope findings `qa` lists per task; they become issues, never tasks of the open phase (rule 12) | `2` |
| `autonomy` | `gated` (default): the lead asks before each phase and each commit; `auto`: it skips those two OKs and commits locally after QA passes, but still stops on the hard stops of rule 17 | `auto` |
| `known_facts` | one-line facts every agent must respect (library quirks, conventions) | `- "Never call X on an existing Y"` |
| `egm` | EGM gates are required (rule 14); only chooses when two run: `design_before_specify` ask/always, `drift_report` handoff/release | `drift_report: handoff` |

The template with comments is `skills/setup/templates/workflow.yaml`.

## What's inside

```
crew/
├── .claude-plugin/
│   ├── plugin.json            # plugin manifest (name, version)
│   └── marketplace.json       # lets this repo be added with /plugin marketplace add
├── agents/
│   ├── dev.md                 # Opus, worktree, preloads tdd
│   ├── dev-light.md           # Sonnet, worktree
│   ├── dev-tests.md           # Sonnet, worktree, preloads tdd
│   └── qa.md                  # Opus, read-only, preloads code-review (Standards), project memory
├── hooks/hooks.json           # PreToolUse guards (apply to this plugin's agents only)
├── scripts/
│   ├── guard-git-writes.sh    # agents: no commit/push/reset --hard/rebase/merge/tag/branch -D,
│   │                          #   no git clean -f / checkout . / restore .
│   └── guard-tests-only.sh    # dev-tests: writes only under tests_dir + agent-reports/
└── skills/
    ├── workflow/SKILL.md      # the lead's rules (routing, QA loop, commit gate); references/ = flow diagram, request templates
    ├── intake/SKILL.md        # triaged GitHub issue → tasks or /speckit-specify
    ├── setup/SKILL.md         # requirements checklist + project setup
    ├── setup/templates/       # workflow.yaml, claude-md-snippet.md, progress.md,
    │                          # pre-commit-python.yaml, pre-commit-generic.yaml
    ├── retake/SKILL.md        # start-of-session orientation (read-only)
    └── handoff/SKILL.md       # end-of-session steps
```

How the guards tell agents apart: Claude Code passes `agent_type` (e.g. `crew:dev-tests`) in
every hook input fired inside a subagent; the main session has none, so the lead always passes.
Plugin agents ignore `hooks:` in their own frontmatter, which is why the guards live in
`hooks/hooks.json`.

## Customizing and updating

- **Models / effort / turn limits**: edit the frontmatter of `agents/*.md` (`model: opus|sonnet|haiku`
  or a full model ID, `effort`, `maxTurns`). Each dev agent's prompt also states its turn limit under *Turn limit*: change both.
- **Rules**: edit `skills/workflow/SKILL.md`. Project-specific facts belong in each project's
  `.claude/workflow.yaml`, not in the plugin.
- **Validate** after any change: `claude plugin validate .` and
  `claude plugin validate .claude-plugin/plugin.json`.
- **Release**: bump `version` in `.claude-plugin/plugin.json`, commit, push. On each laptop:
  `/plugin marketplace update lorenzo-plugins`, then restart or `/reload-plugins`.
- Keep `.gitattributes` (`eol=lf`): bash hook scripts with CRLF line endings fail on Windows.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `/plugin marketplace add` says repository not found | private repo: run `gh auth login` (or set git credentials) on that machine |
| `/crew:*` skills don't show | plugin not enabled for this scope: `/plugin` → enable; restart or `/reload-plugins` |
| agent reports `BLOCKED: wrong base` | the request had no `Base:` line or the commit isn't in the worktree; the lead re-dispatches with its local HEAD |
| hook error `bash: not found` | install Git for Windows (bash) and restart Claude Code |
| `dev-tests` blocked writing a fixture | the fixture is outside `tests_dir`; move it under the tests folder or change `tests_dir` |
| agents don't seem to know the `tdd` rules | `tdd` skill missing: `npx skills add mattpocock/skills -g -s tdd` |
| leftover `.claude/worktrees/agent-*` | `git worktree remove --force <path>`, `git branch -D <branch>`, `git worktree prune` |

## References

- Spec Kit — <https://github.com/github/spec-kit>
- Claude Code docs — <https://code.claude.com/docs/en/overview>
  - Plugins (create) — <https://code.claude.com/docs/en/plugins/create>
  - Plugin components (agents, hooks, skills) — <https://code.claude.com/docs/en/plugins/components>
  - Plugin manifest reference — <https://code.claude.com/docs/en/plugins-reference>
  - Plugin marketplaces — <https://code.claude.com/docs/en/plugins/marketplace-reference>
  - Subagents — <https://code.claude.com/docs/en/sub-agents>
  - Hooks — <https://code.claude.com/docs/en/hooks>
  - Skills — <https://code.claude.com/docs/en/skills>
- `npx skills` CLI — <https://github.com/vercel-labs/skills>
- `tdd`, `grilling`, `grill-with-docs`, `domain-modeling`, `diagnosing-bugs`, `claude-handoff`, `triage`, `setup-matt-pocock-skills` skills — <https://github.com/mattpocock/skills> (`triage`: <https://www.skills.sh/mattpocock/skills/triage>) (`claude-handoff`: <https://www.skills.sh/mattpocock/skills/claude-handoff>)
- EGM (required document-review gates: design before `/speckit-specify`, `spec.md`, `plan.md`, `tasks.md`,
  drift at handoff or release; `egm:` in `.claude/workflow.yaml`, workflow rule 14,
  `skills/workflow/references/egm.md`) — <https://github.com/google/elephant-goldfish-model>
  (separate plugin: `claude plugin marketplace add google/elephant-goldfish-model` then
  `claude plugin install egm@egm`)
- uv — <https://docs.astral.sh/uv/>
- GitHub CLI — <https://cli.github.com/>

## Upgrading from lead-dev-qa

v1.0.0 renamed the plugin from `lead-dev-qa` to `crew`. Commands, agents and the qa memory folder
follow the new name: `/lead-dev-qa:retake` → `/crew:retake`, `lead-dev-qa:dev` → `crew:dev`.

1. `claude plugin uninstall lead-dev-qa@lorenzo-plugins` (per scope you installed it in), then
   `claude plugin marketplace update lorenzo-plugins` and `claude plugin install crew@lorenzo-plugins`.
2. In each project: `.claude/settings.json` `enabledPlugins` → `"crew@lorenzo-plugins": true`
   (and `extraKnownMarketplaces` repo → `lorenzo1285/crew`).
3. In each project's `CLAUDE.md`, replace `lead-dev-qa:` with `crew:`.
4. Move qa's notes: `git mv .claude/agent-memory/lead-dev-qa-qa .claude/agent-memory/crew-qa`
   (Claude Code names the folder after the agent, `:` → `-`).

## License

MIT — see [LICENSE](LICENSE).
