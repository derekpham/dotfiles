---
name: pr-create
description: >
  Use this skill whenever the user wants to draft, open, create, send, or submit a pull request (e.g. "open a PR", "draft a PR", "make a PR", "ship this as a PR", "gh pr create"). Enforces a Why-first PR description format: the skill asks the human for the motivation before writing anything, then drafts a title and body in their words and creates the PR as a draft via `gh pr create --draft`.
---

Open a pull request the way Derek wants them opened.

## 1. Ask why first — wait for the answer

Before drafting the title or body, ask the human (via `AskUserQuestion` / `AskQuestion`): **why is this change necessary?**

Do **not** infer the motivation from the diff, branch name, or commit messages. The whole point of this skill is that the diff already explains *what*; only the human can explain *why*. The user's answer becomes the foundation of both the title and the `## Why` section.

If the user volunteered a clear, specific motivation earlier in this same conversation, you can skip the question and use that. When in doubt, ask.

## 2. Title

The title must summarize **both the why and the how** in under ~70 characters. The motivation half comes from the user's answer; the implementation half can come from the diff.

- Good: "Drop nil checks in config loader so bad inputs fail loudly"  *(why + how)*
- Bad: "Refactor config loader"  *(how only)*
- Bad: "Make config loading better"  *(neither half is specific)*

## 3. Body

The body **must** begin with `## Why`, followed by a brief `## How`.

```markdown
## Why
<the user's motivation, in their words>

## How
<1–3 bullets or a short paragraph summarizing the approach>
```

- **`## Why`** — use the user's words from step 1, not your paraphrase.
- **`## How`** — a brief summary of the *approach*, not a line-by-line restatement of the diff. Enough that a reviewer knows what to expect before they open the file tree (e.g. "Replace the recursive walk with `fs.WalkDir`; drop the manual symlink loop since `WalkDir` handles it"). Keep it tight — if you're describing every file you touched, you're rewriting the diff.

Skip `## Summary` and `## Test plan` unless they add information the diff doesn't already convey:

- A manual test that ran outside CI.
- A non-obvious behavior change a reviewer would miss from the diff alone.
- A follow-up that's intentionally out of scope.

If they don't add anything, omit them. The `## Why` and `## How` are the sections that earn their space.

## 4. Always create as a draft

Push the current branch first. For a personal repository (`nameWithOwner` from
`gh repo view` starts with `derekpham/`) outside a Claude Code worktree, always
push over HTTPS with `gh` as the credential helper; don't try SSH first:

```bash
repo_url=$(gh repo view --json url --jq .url)
branch=$(git branch --show-current)
GIT_CONFIG_GLOBAL=/dev/null git \
  -c credential.helper='!gh auth git-credential' \
  push "${repo_url}.git" "HEAD:refs/heads/${branch}"
```

This push sets no upstream, so pass `--head "$branch"` to `gh pr create`.

Inside a Claude Code worktree, isolation refuses git commands that set
`GIT_CONFIG_GLOBAL` or redirect into the git dir, so push with plain
`git push -u origin HEAD`, one git command at a time. Leave the existing Roblox
push workflow unchanged.

Use `gh pr create --draft …`. Do not ask permission to draft — just draft it. The user marks the PR ready for review themselves when they're ready.

After `gh pr create` succeeds in a personal repository, arm session-end
worktree cleanup by recording the pushed commit in a per-worktree ref:

```bash
git update-ref refs/worktree/cleanup-armed HEAD
```

Refresh this marker after every later successful push. Never create it before
the push and PR creation succeed.

Pass the body via heredoc to preserve formatting:

```bash
gh pr create --draft --title "…" --body "$(cat <<'EOF'
## Why
…

## How
…
EOF
)"
```

Return the PR URL when done.
