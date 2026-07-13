# Issue State Machine

- `eligible`: objective enough to plan or implement now
- `needs-clarification`: missing verifiable trace, scope, or acceptance criteria
- `not-actionable`: duplicate, out of scope, or unsuitable; comment and label only

Rules:
- never close issues automatically in this POC
- post clarification before treating a vague issue as eligible
- treat the issue set at run start as the fixed run boundary

When an issue becomes `eligible`:
- create a dedicated branch and worktree from `main`
- keep that branch scoped to exactly one issue
