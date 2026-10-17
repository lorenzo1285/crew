---
name: setup
description: Check the requirements of the lead-dev-qa workflow in the current project and set it up — Spec Kit, git, bash, the tdd and code-review skills, the project's .claude/workflow.yaml, the CLAUDE.md pointer and progress.md. Use once per project, or when the workflow skill finds .claude/workflow.yaml missing.
---

# Set up the lead-dev-qa workflow in a project

Go through the checklist in order. For each item, check it yourself first. Mark it ✅ or ❌, and
for ❌ give the user the install command. Do not install anything without the user's OK. Show the
filled checklist at the end.

## 1. Requirements checklist

| # | Requirement | How to check | If missing |
|---|---|---|---|
| R1 | **git repository** with a main branch | `git rev-parse --git-dir`; `git branch --list` | `git init -b main` (ask first) |
| R2 | **bash** for the plugin hooks (on Windows: Git Bash, which Claude Code already uses) | `bash --version` | install Git for Windows |
| R3 | **uv** (installs the Spec Kit CLI) | `uv --version` | see https://docs.astral.sh/uv/getting-started/installation/ |
| R4 | **Node.js / npx** (installs the skills) | `npx --version` | install Node.js LTS |
| R5 | **Spec Kit** CLI (`specify`) | `specify --version` (or `uv tool list` shows `specify-cli`) | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` |
| R6 | **Spec Kit initialised in this project** for Claude | `.specify/` exists and `.claude/skills/speckit-implement/SKILL.md` exists | `specify init --here --integration claude` (ask first: it adds files) |
| R7 | **constitution** written | `.specify/memory/constitution.md` exists and is not the template | run `/speckit-constitution` |
| R8 | **`tdd` skill** (preloaded by `dev` and `dev-tests`) | `~/.claude/skills/tdd/SKILL.md` or `.claude/skills/tdd/SKILL.md` exists | `npx skills add mattpocock/skills -g -s tdd` — without it the agents still run, but lose the test-quality guidance |
| R9 | **`code-review` skill** (preloaded by `qa`) | it appears in the session's skill list (built into Claude Code) | update Claude Code (`claude update`) |
| R10 | **test runner** works | run the `test_command` you will put in the config (step 2) once | fix the project's test setup first |
| R11 | **optional skills**: `grilling`, `grill-with-docs` (spec interviews; needs `grilling` + `domain-modeling`), `domain-modeling`, `diagnosing-bugs`, `claude-handoff` (handoff step 7: continue in a fresh background session) | skill list | `npx skills add mattpocock/skills -g -s grilling -s grill-with-docs -s domain-modeling -s diagnosing-bugs -s claude-handoff` |
| R12 | **plugin enabled** in this project | `/plugin` lists `lead-dev-qa` as enabled | `/plugin` → enable |

R1–R10 and R12 must be ✅ before running `/speckit-implement`; R11 is optional. After installing a
skill, the user restarts Claude Code (or runs `/reload-plugins`) so it shows in the skill list.

The templates named below are in `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/`.

## 2. Project config

If `.claude/workflow.yaml` does not exist, copy `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/workflow.yaml`
to `.claude/workflow.yaml` and fill it in with the user: detect the language and propose values
(Python + uv → `uv run pytest -q`; Node → `npm test`; Go → `go test ./...`), show them, and ask
only for what you cannot detect. Keep the file in git.

## 3. CLAUDE.md pointer

Without this line nothing starts the workflow (a plugin's own CLAUDE.md is not loaded). If the
project's `CLAUDE.md` does not already say it, append the text of `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/claude-md-snippet.md`.

## 4. progress.md

When a feature folder exists (`<specs_dir>/<NNN-name>/` with `tasks.md`) and has no
`progress.md`, create it from `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/progress.md`.

## 5. .gitignore

Make sure the agents' worktree folder is ignored: `.claude/worktrees/` in `.gitignore`.

## 6. Report

Show the checklist with ✅ / ❌, the files created or changed, and what the user still has to do.
The first command afterwards is `/speckit-implement <first task>`.
