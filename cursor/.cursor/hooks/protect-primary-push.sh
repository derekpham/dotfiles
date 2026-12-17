#!/usr/bin/env bash

set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

payload=$(cat 2>/dev/null || true)
command_text=$(printf '%s' "$payload" | jq -r '.command // ""' 2>/dev/null)

if printf '%s' "$command_text" | grep -Eq '(^|[;&|[:space:]])git([[:space:]][^;&|]*)?[[:space:]]+push([[:space:]]|$)' &&
   printf '%s' "$command_text" | grep -Eq "(^|[[:space:]:/+\"'])(master|main)([[:space:];&|\"']|$)"; then
  jq -cn '{
    permission: "deny",
    user_message: "Blocked: git push to master/main is not allowed. Push a feature branch and open a PR instead.",
    agent_message: "Blocked: git push to master/main is not allowed. Push a feature branch and open a PR instead."
  }'
  exit 0
fi

printf '{"permission":"allow"}\n'
