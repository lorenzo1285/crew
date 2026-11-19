---
name: setup
description: "Check and set up the lead-dev-qa workflow in a project (Spec Kit, git, skills, .claude/workflow.yaml). Use once per project or when workflow.yaml is missing. Not for running tasks."
metadata:
  author: lorenzo1285
  tags: [setup, spec-kit, workflow]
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
| R9 | **`code-review` skill** (preloaded by `qa`) | `~/.claude/skills/code-review/SKILL.md` or `.claude/skills/code-review/SKILL.md` exists (mattpocock/skills' two-axis Standards+Spec version) | `npx skills add mattpocock/skills -g -s code-review` — without it `qa` falls back to Claude Code's own built-in `code-review` skill, a single-pass bug scan with no Standards/Spec split |
| R10 | **test runner** works | run the `test_command` you will put in the config (step 2) once | fix the project's test setup first |
| R11 | **optional skills**: `grilling`, `grill-with-docs` (spec interviews; needs `grilling` + `domain-modeling`), `domain-modeling`, `diagnosing-bugs` (dev on bug-fix tasks), `claude-handoff` (handoff step 7: continue in a fresh background session), `triage` + `setup-matt-pocock-skills` (GitHub issues → `/lead-dev-qa:intake`, step 7) | skill list | `npx skills add mattpocock/skills -g -s grilling -s grill-with-docs -s domain-modeling -s diagnosing-bugs -s claude-handoff -s triage -s setup-matt-pocock-skills` |
| R12 | **plugin enabled** in this project | `/plugin` lists `lead-dev-qa` as enabled | `/plugin` → enable |
| R13 | **optional: pre-commit** (fast checks on every commit, step 6) | `pre-commit --version` | `uv tool install pre-commit` |
| R14 | **optional: EGM plugin** (document review gates, step 8) | `/plugin` lists `egm` as enabled | `claude plugin marketplace add google/elephant-goldfish-model` then `claude plugin install egm@egm` |

R1–R10 and R12 must be ✅ before running `/speckit-implement`; R11, R13 and R14 are optional. After installing a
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

## 6. Pre-commit checks (optional — ask the user)

Fast checks that run on every `git commit` (seconds): formatting/lint, broken YAML/JSON/TOML,
files over 500 KB (e.g. a data extract copied into the tests folder), private keys, merge
markers, whitespace. **No tests**: the lead already runs the full suite at the commit gate.
Uses the [pre-commit](https://pre-commit.com/) tool, not Husky: it needs no Node and keeps the
repo's existing `.git/hooks/` working (Husky's `core.hooksPath` would switch them off).

Explain this to the user with one example ("a 200 MB CSV copied into `tests/fixtures/` is stopped
at commit"), then ask whether to add it. If yes:

1. If `.pre-commit-config.yaml` already exists, keep it; only set `precommit_command` (point 5).
2. Otherwise copy `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/pre-commit-python.yaml` (Python
   project) or `pre-commit-generic.yaml` (anything else; offer to add the language's formatter
   hook) to `.pre-commit-config.yaml`.
3. `pre-commit install` (writes `.git/hooks/pre-commit`; tell the user if a pre-commit hook was
   already there, since it is replaced).
4. `pre-commit run --all-files` once and show the result.
   - **New project / few files**: commit the fixes with the setup files.
   - **Existing codebase**: the first run can reformat many files. Do not mix that into a task:
     show the count (`git diff --stat`) and ask; on yes it is its own commit
     ("Format codebase with pre-commit"), on no remove the formatter hooks and keep the rest.
5. Set `precommit_command: "pre-commit run --files {files}"` in `.claude/workflow.yaml`.

## 7. GitHub issues (optional — only if the project receives issues)

If `gh issue list` shows issues (or the user expects them) and the `triage` skill is installed,
tell the user to type `/setup-matt-pocock-skills` (user-invoked): it writes
`docs/agents/issue-tracker.md`, `docs/agents/triage-labels.md`, an `## Agent skills` block in
`CLAUDE.md`, and creates the five triage labels. Then the flow is `/triage` → `/lead-dev-qa:intake #N`.
Its `## Agent skills` block and this plugin's workflow line live side by side in `CLAUDE.md`.

## 8. EGM gates (optional — ask the user)

EGM reviews documents with fresh-context reviewers at four points: design before
`/speckit-specify`, `spec.md`, `tasks.md`, and drift before release (`workflow` rule 14,
`skills/workflow/references/egm.md`). Explain it with one example ("gate 3 flags a task like
'write failing tests for X' that never says which error X raises, before an agent starts on it"),
mention that each review starts several agents, then ask whether to turn the gates on. If yes and
R14 is ✅, add to `.claude/workflow.yaml`:

```yaml
egm:
  design_before_specify: ask   # ask | always | never
  review_spec: true
  review_tasks: true
  drift_report: release        # never | handoff | release
```

and let the user switch single gates off. If no, leave the block out.

## 9. Report

Show the checklist with ✅ / ❌, the files created or changed, and what the user still has to do.
The first command afterwards is `/speckit-implement <first task>`.
