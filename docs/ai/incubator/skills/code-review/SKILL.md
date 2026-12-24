---
name: code-review
invocation: model-invoked
description: Deep review of a diff, branch, or PR before merge. Walk the change, score risk, check quality dimensions, and produce actionable findings. Use when user says "review this", "code review", "review my changes/PR/diff", or before opening a PR.
---

# Code Review

A deep, explicit review — deeper than the always-on verification rule. Run it on a diff, a branch, or a PR, typically before merge.

## 1. Establish scope

- Get the diff: `git diff <base>...HEAD` (or the PR's changed files).
- Read the change **and** the surrounding code it touches. A diff without context is a guess.
- Confirm the change matches its stated intent. A mismatch is the first finding.

## 2. Walk the diff

For each hunk, ask:

- **Correctness** — does it do what it claims? Edge cases, off-by-one, null/empty, ordering.
- **Behavior change** — does it change existing callers' expectations?
- **Tests** — is the new behavior covered? Does the test fail without the change?
- **Error handling** — failures surfaced at the boundary, not swallowed.
- **Security** — secrets, injection, authz, unsafe input. Stop and warn (see safety-guardrails).
- **Simplicity** — could this be smaller? Dead code, unused params, premature abstraction.

## 3. Risk score

- **High** — auth, data migration, money, concurrency, public API.
- **Medium** — new feature path, refactor across call sites.
- **Low** — docs, comments, isolated internal change.

## 4. Verify, don't assume

Run the smallest relevant check for the changed files (tests, build, lint). Do not approve from reading alone.

## 5. Output

Findings as `[severity] file:line — issue — suggested fix`.
Severity: `blocker | major | minor | nit`.

End with: what you verified, residual risks, and any missing checks.
