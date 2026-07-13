# GitHub Issue Loop POC

Purpose:
- snapshot open issues for a run
- classify each issue
- comment on vague issues
- start implementation on eligible issues

This is a branch-local POC, not a promoted reusable skill.

## Active Constraints

- each actionable issue gets a separate branch and worktree from `main`
- clarification-only issues stay in comment-only mode until they become eligible
- Parked requirement: Trae Cloud execution tracking lives in issue `#8`.

## First Run Status

- issue `#1`: clarification requested before implementation
- issue `#5`: first minimal rule-pack slice implemented on branch
