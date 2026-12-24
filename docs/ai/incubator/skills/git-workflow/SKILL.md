---
name: git-workflow
invocation: user-invoked
description: Branch-per-issue git workflow with worktrees, small commits, and PR/merge hygiene. Use when starting issue work, creating branches or worktrees, committing, or opening and merging PRs.
---

# Git Workflow

Branch-per-issue, isolated worktrees, small commits.

## Branching

- One issue = one branch. Never implement two issues on one branch.
- Branch from `main`: `git worktree add -b issue-<n> <path> main`
  (helper: `scripts/loop_issue_worktree.sh --issue <n>`).
- Keep issue work isolated until reviewed. Never auto-close issues.

## Commits

- Small, focused, one concern each.
- Conventional message `type(scope): why` — explain **why**, not what.
- Stage specific files by name. Never `git add -A` blindly (secrets, binaries).
- Never commit secrets. Warn if asked to.

## PRs

- Open from the issue branch and link the issue.
- Include: what changed, why, how verified, residual risk.
- Run the smallest relevant verification before requesting review, then hand off to `/code-review`.

## Merge

- Merge only after review and green checks.
- Delete the branch and remove the worktree after merge.
- Never force-push to `main`. No destructive git ops without an explicit user request.
