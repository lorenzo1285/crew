#!/usr/bin/env bash
# PreToolUse hook (Bash/PowerShell). Blocks git commands that change history or the
# remote when they come from one of this plugin's agents (dev, dev-light, dev-tests, qa).
# Only the lead session commits, after QA passes. The lead's own calls carry no
# agent_type, so they always pass.
# Plugin hooks fire for every session and subagent, so the agent check comes first.
# Exit 2 blocks the call and sends stderr to the agent.
input=$(cat)
agent=$(printf '%s' "$input" | grep -oE '"agent_type"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 \
  | sed -E 's/^"agent_type"[[:space:]]*:[[:space:]]*"//; s/"$//')
case "$agent" in
  dev|dev-light|dev-tests|qa|*:dev|*:dev-light|*:dev-tests|*:qa) ;;
  *) exit 0 ;;
esac
if printf '%s' "$input" | grep -Eq 'git(\.exe)?([[:space:]]+(-C|-c|--git-dir|--work-tree|--namespace|--exec-path)[[:space:]]+[^[:space:]]+|[[:space:]]+-[^[:space:]]*)*[[:space:]]+(commit|push|reset[[:space:]]+--hard|rebase|merge|tag|branch[[:space:]]+-[dD])([[:space:]"]|$)'; then
  echo "Blocked: agents must not commit, push, reset --hard, rebase, merge, tag or delete branches. Leave the changes uncommitted in your worktree; the lead commits after QA." >&2
  exit 2
fi
exit 0
