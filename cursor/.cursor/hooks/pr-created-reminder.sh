#!/usr/bin/env bash

set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0
[ -f "$HOME/.claude/skills/ship/SKILL.md" ] || [ -f "$HOME/.cursor/skills/ship/SKILL.md" ] || exit 0

payload=$(cat 2>/dev/null || true)
command_text=$(printf '%s' "$payload" | jq -r '.tool_input.command // ""' 2>/dev/null)

if printf '%s' "$command_text" | grep -Eq '(^|[;&|[:space:]])gh[[:space:]]+pr[[:space:]]+create([[:space:]]|$)'; then
  jq -cn '{
    additional_context: "PR created. CI monitoring is OFF and stays off through implementation and review cycles. When all changes are done and reviewed, run /ship to arm the CI-monitoring loop and drive it green."
  }'
fi
