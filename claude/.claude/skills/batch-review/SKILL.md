---
name: batch-review
description: >
  Run correctness, architecture, and security reviews across a range of PRs, a commit range, or a feature that was claimed to be implemented, and audit each claim against the code. Manual only: invoke when the user says "/batch-review", "review PRs 12-18", "review commits A..B", "review everything since <ref>", or "check feature X was actually implemented". This is how personal repos (`github.com` remotes) get subagent reviews; they skip per-PR reviews. Do NOT use for a single PR on GitHub (that's pr-review) or for CI (that's ship).
---

Review a batch of already-written work in one pass, and check that what was claimed is actually there.

## 1. Resolve the scope to a diff

The user gives one of:

- **PRs**: numbers, a span ("12-18"), or a search ("my merged PRs this week"). Get each with `gh pr view <n> --json number,title,body,state,baseRefName,headRefOid,mergeCommit,files`.
- **Commits**: a range (`A..B`), a starting ref ("since v1.2"), or a list of SHAs.
- **Feature**: a name or feature doc. Find the feature doc or saved plan and collect the checklist items marked done. Map them to PRs and commits with `gh pr list --state all --search "<terms>"` and `git log --grep`.

Turn it into one review range `<base>..<head>`:

- Merged PRs that are contiguous on the default branch: `<base>` is the first parent of the earliest merge commit, `<head>` is the latest merge commit.
- Open, stacked PRs: `<base>` is the bottom PR's base, `<head>` is the top PR's head.
- Non-contiguous PRs or commits: keep a list of per-PR or per-commit diffs (`gh pr diff <n>`, `git show <sha>`) instead of one range, and note which unrelated commits fall in between.

Run `git fetch` first so the refs exist locally (for personal repos, fetch over HTTPS with `gh auth git-credential`). Show the user the resolved range, the PRs and commits in it, and `git diff --stat <base>..<head>`, and confirm before launching reviewers.

## 2. Build the claims list

Collect what the work says it does, one line per claim, each tagged with its source:

- PR titles and the `## Why` / description of each PR.
- Feature doc or plan checklist items marked done.
- Commit subjects, only when there is no PR or doc.

Drop pure process claims ("addressed review comments"). Keep claims about behavior, tests, and docs.

## 3. Launch the reviewers in parallel

In a single message, launch these subagents (`Task` in Cursor, `Agent` in Claude Code). Each gets the repo path, the explicit range (or diff list), and the claims list. Tell each one to use `git diff <base>..<head>` and `git log <base>..<head>` instead of its default base-branch diff, and to read changed files at `<head>`.

- `pr-correctness`: correctness, error handling, test coverage, and static rules. Also ask it to audit every claim: implemented, partially implemented, or missing, with tests or without, citing `file:line` evidence.
- `pr-architecture`: design, abstractions, and module boundaries across the whole range. Ask it to flag abstractions that only make sense in one PR but not the whole, duplication between PRs, and dead code left after later PRs.
- **Security review**: run it when the range touches auth, credentials, crypto, storage, network input, or a trust boundary, or when the user asks. In Cursor, use the `security-review` subagent with `model: gpt-6.3-astra-high` (or `claude-opus-5-5-high` if the code was written by GPT). Its fixed prompt only takes branch changes, so create a temporary worktree detached at `<head>`, point it there, and put the range under `Custom Instructions` ("review only changes in `<base>..<head>`"). Remove that worktree afterwards. In Claude Code, launch a general-purpose agent with a security-review brief over the range.

Large ranges (over ~2,000 changed lines): split by PR or by feature area and run one set of reviewers per slice, then add one `pr-architecture` pass over the full `--stat` and the slice reports to catch issues across slices.

## 4. Report

Combine and deduplicate the results into one report:

1. **Claims audit**: a table of claim, source, status (`done`, `done, untested`, `partial`, `missing`), and evidence (`file:line`). Put `missing` and `partial` first.
2. **Findings**: blockers, then suggestions, then nits. Each cites `file:line` at `<head>` and the PR or commit that introduced it.
3. **Not reviewed**: anything skipped (unreachable commits, generated files, slices without a reviewer).

Do not fix anything or post to GitHub. Ask the user which findings to fix. Fixes follow the normal coding workflow: a new worktree from the default branch, a code-writer subagent, and `pr-create`.
