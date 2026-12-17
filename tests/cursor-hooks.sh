#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
push_hook="$repo_root/cursor/.cursor/hooks/protect-primary-push.sh"
pr_hook="$repo_root/cursor/.cursor/hooks/pr-created-reminder.sh"
cleanup_hook="$repo_root/cursor/.cursor/hooks/worktree-cleanup.sh"

# --- protect-primary-push.sh ---
assert_push() {
  local cmd=$1 want=$2 got
  got=$(jq -cn --arg c "$cmd" '{command: $c}' | "$push_hook" | jq -r .permission)
  if [[ "$got" != "$want" ]]; then
    echo "FAIL protect-primary-push ($cmd): got '$got', want '$want'" >&2
    exit 1
  fi
}

assert_push "git push origin master" deny
assert_push "git push origin main" deny
assert_push "git push origin +main" deny
assert_push "git push origin HEAD:refs/heads/main" deny
assert_push 'git -c credential.helper=!gh push https://github.com/u/r.git "HEAD:refs/heads/main"' deny
assert_push "git -C /tmp/repo push origin 'master'" deny
assert_push "git fetch origin master" allow
assert_push "git push origin feature-branch" allow
assert_push "git status" allow

# --- pr-created-reminder.sh ---
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home/.claude/skills/ship"
touch "$tmp/home/.claude/skills/ship/SKILL.md"

out=$(HOME="$tmp/home" "$pr_hook" <<<"$(jq -cn '{tool_input: {command: "gh pr create --draft --title x"}}')")
[[ "$(jq -r .additional_context <<<"$out")" == *"PR created."* ]]

out=$(HOME="$tmp/home" "$pr_hook" <<<"$(jq -cn '{tool_input: {command: "gh pr view"}}')")
[[ -z "$out" ]]

# --- worktree-cleanup.sh ---
primary="$tmp/primary"
wt="$tmp/wt"
git init -q "$primary"
git -C "$primary" -c user.name=t -c user.email=t@t commit --allow-empty -qm init
git -C "$primary" worktree add -q -b feat "$wt"

# Unarmed worktree stays intact
jq -cn --arg cwd "$wt" '{cwd: $cwd, workspace_roots: [$cwd]}' | "$cleanup_hook"
[[ -d "$wt" ]]

# Armed but dirty worktree stays intact
git -C "$wt" update-ref refs/worktree/cleanup-armed HEAD
touch "$wt/dirty"
jq -cn --arg cwd "$wt" --arg root "$primary" '{cwd: $cwd, workspace_roots: [$root]}' | "$cleanup_hook"
[[ -d "$wt" ]]
rm "$wt/dirty"

# Armed and clean worktree is removed even when workspace_roots[0] is primary checkout
jq -cn --arg cwd "$wt" --arg root "$primary" '{cwd: $cwd, workspace_roots: [$root]}' | "$cleanup_hook"
[[ ! -d "$wt" ]]

echo "cursor-hooks tests: all passed"
