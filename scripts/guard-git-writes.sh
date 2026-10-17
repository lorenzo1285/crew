#!/usr/bin/env bash
# PreToolUse hook (Bash/PowerShell). Blocks git commands that change history or the
# remote, or throw away uncommitted work, when they come from one of this plugin's agents
# (dev, dev-light, dev-tests, qa).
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
# Commands that throw away uncommitted work: git clean -f, git checkout [<ref>] [--] .,
# git restore . (git restore --staged . only unstages, so it is allowed).
opts='git(\.exe)?([[:space:]]+(-C|-c|--git-dir|--work-tree|--namespace|--exec-path)[[:space:]]+[^[:space:]]+|[[:space:]]+-[^[:space:]]*)*[[:space:]]+'
end='([[:space:]";&|)]|$)'
discard=0
if printf '%s' "$input" | grep -Eq "${opts}clean([[:space:]]+-[^[:space:]]*)*[[:space:]]+(-[a-eg-zA-Z]*f[a-zA-Z]*|--force)${end}"; then
  discard=1
elif printf '%s' "$input" | grep -Eq "${opts}checkout([[:space:]]+-[^[:space:]]*)*([[:space:]]+[^-[:space:]][^[:space:]]*)?([[:space:]]+--)?[[:space:]]+\.${end}"; then
  discard=1
else
  restore=$(printf '%s' "$input" | grep -oE "${opts}restore([[:space:]]+-[^[:space:]]*)*[[:space:]]+\.${end}" | head -1)
  if [ -n "$restore" ]; then
    if printf '%s' "$restore" | grep -Eq '[[:space:]](--staged|-S)([[:space:]]|$)' \
       && ! printf '%s' "$restore" | grep -Eq '[[:space:]](--worktree|-W)([[:space:]]|$)'; then
      :
    else
      discard=1
    fi
  fi
fi
if [ "$discard" = 1 ]; then
  echo "Blocked: agents must not discard uncommitted work (git clean -f, git checkout ., git restore .). Leave the files as they are and report it; the lead decides." >&2
  exit 2
fi
exit 0
