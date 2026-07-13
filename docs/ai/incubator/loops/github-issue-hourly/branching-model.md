# Branching Model

Each actionable issue in this POC gets its own branch and worktree from `main`.

Rules:
- never implement two issues on the same branch
- create the issue branch from `main`
- keep issue-scoped work isolated until reviewed
- treat clarification-only issues as comments first, with no implementation
  branch until they become eligible

Suggested helper:

```bash
scripts/loop_issue_worktree.sh --issue 5
```
