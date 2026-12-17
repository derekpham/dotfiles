#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_home=$(mktemp -d)
trap 'rm -rf "$test_home"' EXIT

old_skill_dir="$test_home/.agents/skills/pr-create"
mkdir -p "$old_skill_dir"
ln -s "$repo_root/codex/.agents/skills/pr-create/SKILL.md" "$old_skill_dir/SKILL.md"

HOME="$test_home" "$repo_root/install.sh" codex >/dev/null

for skill in pr-create pr-review ship; do
  target="$repo_root/codex/.agents/skills/$skill"
  installed="$test_home/.agents/skills/$skill"
  [[ -L "$installed" ]]
  [[ "$(readlink "$installed")" == "$target" ]]
  [[ ! -L "$installed/SKILL.md" ]]
done

[[ -L "$test_home/.codex/AGENTS.md" ]]

HOME="$test_home" "$repo_root/install.sh" cursor >/dev/null

[[ -L "$test_home/.cursor/hooks.json" ]]
[[ -L "$test_home/.cursor/rules/workflow.mdc" ]]
for hook in protect-primary-push.sh pr-created-reminder.sh worktree-cleanup.sh; do
  [[ -L "$test_home/.cursor/hooks/$hook" ]]
  [[ -x "$test_home/.cursor/hooks/$hook" ]]
done
for agent in code-writer code-writer-hard design-architect design-reviewer pr-correctness pr-architecture; do
  [[ -L "$test_home/.cursor/agents/$agent.md" ]]
done

[[ -f "$test_home/.cursor/cli-config.json" ]]
[[ ! -L "$test_home/.cursor/cli-config.json" ]]
[[ "$(jq -r '.approvalMode' "$test_home/.cursor/cli-config.json")" == "unrestricted" ]]

cat > "$test_home/.cursor/cli-config.json" <<'EOF'
{
  "version": 1,
  "approvalMode": "allowlist",
  "authInfo": { "email": "test@example.com" }
}
EOF

HOME="$test_home" "$repo_root/install.sh" cursor >/dev/null

[[ "$(jq -r '.approvalMode' "$test_home/.cursor/cli-config.json")" == "unrestricted" ]]
[[ "$(jq -r '.authInfo.email' "$test_home/.cursor/cli-config.json")" == "test@example.com" ]]
