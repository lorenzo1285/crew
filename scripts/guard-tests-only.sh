#!/usr/bin/env bash
# PreToolUse hook (Edit/Write/NotebookEdit). The dev-tests agent writes failing tests
# only; the implementation is a separate task. Blocks its edits outside the tests
# folder and its own report under agent-reports/. Every other agent and the lead pass.
# The tests folder comes from `tests_dir:` in <project>/.claude/workflow.yaml (default: tests).
# Paths are checked relative to the agent's working folder (its worktree, `cwd` in the
# hook input), so folder names above the project never count.
# Exit 2 blocks the call and sends stderr to the agent.
input=$(cat)

field() {  # first "name": "value" in the input, backslashes turned into slashes
  printf '%s' "$input" | grep -oE "\"$1\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -1 \
    | sed -E "s/^\"$1\"[[:space:]]*:[[:space:]]*\"//; s/\"\$//; s#\\\\\\\\#/#g; s#\\\\#/#g"
}

agent=$(field agent_type)
case "$agent" in
  dev-tests|*:dev-tests) ;;
  *) exit 0 ;;
esac

tests_dir=tests
config="${CLAUDE_PROJECT_DIR:-.}/.claude/workflow.yaml"
if [ -f "$config" ]; then
  value=$(sed -nE 's/^tests_dir:[[:space:]]*"?([^"#[:space:]]+)"?.*/\1/p' "$config" | head -1)
  [ -n "$value" ] && tests_dir=${value%/}
fi

path=$(field file_path)
[ -z "$path" ] && path=$(field notebook_path)
cwd=$(field cwd)
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
lpath=$(lower "$path")
lcwd=$(lower "${cwd%/}")

case "$lpath" in
  "$lcwd"/*)
    rel=${path:$(( ${#lcwd} + 1 ))}
    case "$rel" in
      "$tests_dir"/*|agent-reports/*|*/agent-reports/*) exit 0 ;;
    esac
    ;;
  *)
    # outside the worktree: only throwaway probe scripts in a temp/scratchpad folder
    case "$lpath" in
      */scratchpad/*|*/temp/*|/tmp/*|/private/tmp/*|/var/folders/*|/private/var/folders/*) exit 0 ;;
    esac
    ;;
esac
echo "Blocked: dev-tests may only create or change files under $tests_dir/ and its report under agent-reports/ (tried: $path). If the tests need a change outside $tests_dir/, note it in your report for the implementation task." >&2
exit 2
