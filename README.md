# lead-dev-qa

A Claude Code plugin for implementing a [Spec Kit](https://github.com/github/spec-kit) `tasks.md`
with a team of subagents:

- **lead** (your main session) routes each task, asks you before each phase, merges and commits;
- **dev** (Opus) implements design-heavy tasks test-first;
- **dev-light** (Sonnet) does mechanical `[light]` tasks from an example or mapping;
- **dev-tests** (Sonnet) writes the failing tests for `[tests]` tasks and can only write under the
  tests folder;
- **qa** (Opus) reviews every agent task against the spec and the constitution and runs the suite.

Each agent works in its own git worktree from an explicit `Base:` commit. QA FAIL goes back to the
same agent until PASS (capped). Nothing is committed without QA PASS and your OK. A session ends with
a handoff (commit, progress.md, memory, clean worktrees, push).

## What's inside

| Path | What |
|---|---|
| `skills/workflow/` | the rules the lead follows (flow diagram, routing, QA loop, commit gate, templates) |
| `skills/setup/` | requirements checklist + project setup (`.claude/workflow.yaml`, CLAUDE.md line, progress.md) |
| `skills/handoff/` | end-of-session steps |
| `agents/` | `dev`, `dev-light`, `dev-tests`, `qa` |
| `hooks/hooks.json`, `scripts/` | guards: agents can't commit/push; `dev-tests` can't write outside the tests folder. The lead is never blocked. |

## Requirements checklist

| # | Requirement | Check | Install |
|---|---|---|---|
| R1 | git repo | `git rev-parse --git-dir` | `git init -b main` |
| R2 | bash (hooks) | `bash --version` | Git for Windows on Windows |
| R3 | uv | `uv --version` | https://docs.astral.sh/uv/getting-started/installation/ |
| R4 | Node.js / npx | `npx --version` | Node.js LTS |
| R5 | Spec Kit CLI | `specify --version` | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` |
| R6 | Spec Kit in the project | `.specify/` + `.claude/skills/speckit-implement/` | `specify init --here --integration claude` |
| R7 | constitution | `.specify/memory/constitution.md` filled in | `/speckit-constitution` |
| R8 | `tdd` skill (dev, dev-tests) | `~/.claude/skills/tdd/SKILL.md` | `npx skills add mattpocock/skills -g -s tdd` |
| R9 | `code-review` skill (qa) | in the skill list (built in) | `claude update` |
| R10 | test runner works | run your `test_command` | project setup |
| R11 | optional: `grilling`, `grill-with-docs`, `domain-modeling`, `diagnosing-bugs` | skill list | `npx skills add mattpocock/skills -g -s grilling -s grill-with-docs -s domain-modeling -s diagnosing-bugs` |
| R12 | plugin enabled | `/plugin` | `/plugin` → enable |

`/lead-dev-qa:setup` checks all of these for you and sets the project up.

## Install

From a GitHub repo holding this folder (private is fine):

```
/plugin marketplace add <github-user>/lead-dev-qa
/plugin install lead-dev-qa@lorenzo-plugins
```

From a local folder (for trying changes): `claude --plugin-dir <path-to>/lead-dev-qa`.

## Use in a project

1. `/lead-dev-qa:setup` — goes through the checklist, writes `.claude/workflow.yaml` (test command,
   folders, limits), adds the workflow line to `CLAUDE.md`, creates `progress.md`.
2. Spec Kit as usual: `/speckit-specify` → `/speckit-plan` → `/speckit-tasks`. Tag tasks `[light]` or
   `[tests]` where it fits (or let the lead propose the routing).
3. `/speckit-implement <task or phase>` — the lead follows `lead-dev-qa:workflow`.
4. "save everything, commit, push and clear" — the lead runs `lead-dev-qa:handoff`.

Models and effort are set in each agent's frontmatter (`agents/*.md`); edit them there.
