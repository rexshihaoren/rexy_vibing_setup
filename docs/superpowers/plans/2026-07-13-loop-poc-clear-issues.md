# Loop POC Clear Issues Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a branch-local loop POC that can classify the current backlog, post clarification on vague issues, and start clearing the concrete issue about curated coding rules.

**Architecture:** Keep canonical reusable skills untouched and add branch-local incubator artifacts under `docs/ai/incubator/`. Use the incubator docs as the runbook for the POC: issue state rules, clarification templates, and a minimal solver/judge workflow for the first eligible issue. Update issue `#1` by comment only, then implement `#5` with focused repo changes and verification.

**Tech Stack:** Bash scripts, Markdown docs, GitHub issues via `gh`, existing repo scripts and docs.

---

### Task 1: Add branch-local incubator loop docs

**Files:**
- Create: `docs/ai/incubator/README.md`
- Create: `docs/ai/incubator/loops/github-issue-hourly/README.md`
- Create: `docs/ai/incubator/loops/github-issue-hourly/issue-state-machine.md`
- Create: `docs/ai/incubator/loops/github-issue-hourly/clarification-comment.md`

- [ ] **Step 1: Add the incubator root README**

```md
# AI Incubator

This directory holds branch-local or experimental AI workflow artifacts that are not canonical skills yet.

Promotion rule:
- start here
- validate on real repo work
- move into `docs/ai/skills/` only after the artifact proves useful and stable
```

- [ ] **Step 2: Add the loop README**

```md
# GitHub Issue Loop POC

Purpose:
- snapshot open issues for a run
- classify each issue
- comment on vague issues
- start implementation on eligible issues

This is a branch-local POC, not a promoted reusable skill.
```

- [ ] **Step 3: Add the issue state machine**

```md
# Issue State Machine

- `eligible`: objective enough to plan or implement now
- `needs-clarification`: missing verifiable trace, scope, or acceptance criteria
- `not-actionable`: duplicate, out of scope, or unsuitable; comment and label only

Rules:
- never close issues automatically in this POC
- post clarification before treating a vague issue as eligible
- treat the issue set at run start as the fixed run boundary
```

- [ ] **Step 4: Add the clarification template**

```md
Thanks for the proposal. Before treating this as implementation-ready, I need to tighten a few points:

1. What exact repo-level outcome should change if this issue is accepted?
2. What acceptance criteria would let us verify the change is complete?
3. Which parts are required for the first slice, and which are later follow-ups?
4. Does this proposal still align with the current `AGENTS.md` contract?
```

- [ ] **Step 5: Commit**

```bash
git add docs/ai/incubator
git commit -m "docs: add issue loop poc incubator docs"
```

### Task 2: Action issue #1 with clarification instead of implementation

**Files:**
- Modify: GitHub issue `#1` comment thread
- Reference: `AGENTS.md`
- Reference: `docs/ai/incubator/loops/github-issue-hourly/clarification-comment.md`

- [ ] **Step 1: Draft the clarification comment**

```md
Thanks for the proposal. Before treating this as implementation-ready, I want to tighten a few points:

1. This repo now treats `AGENTS.md` as the only canonical root policy file. Should this proposal be rewritten to target `AGENTS.md` rather than `AGENT.md`?
2. What is the smallest first slice: extract canonical skills only, or also move adapter generators at the same time?
3. What acceptance criteria would prove the submodule approach is better than the current in-repo canonical source?
4. Should the first experiment be branch-local and reversible before committing to a multi-repo migration?

I am marking this as clarification-first for the POC so we do not start a broad architecture migration on ambiguous requirements.
```

- [ ] **Step 2: Post the comment**

Run: `gh issue comment 1 --repo rexshihaoren/rexy_vibing_setup --body-file /tmp/issue1-clarification.md`
Expected: comment posted successfully

- [ ] **Step 3: Verify issue remains open and unchanged except for comment**

Run: `gh issue view 1 --repo rexshihaoren/rexy_vibing_setup --comments`
Expected: issue stays open and includes the clarification comment

- [ ] **Step 4: Commit**

```bash
git status --short
git commit --allow-empty -m "chore: action issue 1 with clarification comment"
```

### Task 3: Curate a first minimal rule pack for issue #5

**Files:**
- Create: `.cursor/rules/agent-loop.mdc`
- Create: `.cursor/rules/review-and-verify.mdc`
- Create: `.trae/rules/agent-loop.md`
- Create: `.trae/rules/review-and-verify.md`
- Modify: `AGENTS.md`
- Modify: `README.md`

- [ ] **Step 1: Add a focused Cursor rule for agent loop behavior**

```md
---
description: Follow the repo operating loop for non-trivial work.
globs: ["**/*"]
alwaysApply: true
---

- Understand first, then edit.
- Prefer small, reversible changes.
- Reuse existing repo skills before inventing new prompts.
- Verify work with focused tests or checks before declaring completion.
```

- [ ] **Step 2: Add a focused Cursor rule for review and verification**

```md
---
description: Validate behavior before handoff.
globs: ["**/*"]
alwaysApply: true
---

- Run the smallest relevant verification for changed files.
- Do not claim completion from code edits alone.
- Surface residual risks and gaps clearly.
```

- [ ] **Step 3: Mirror equivalent Trae rules**

```md
# Agent Loop

- Understand first, then edit.
- Prefer small, reversible changes.
- Reuse existing repo skills before inventing new prompts.
- Verify work with focused checks before handoff.
```

```md
# Review And Verify

- Run the smallest relevant verification for changed files.
- Do not claim completion from edits alone.
- Call out residual risks and missing checks.
```

- [ ] **Step 4: Update `AGENTS.md` with a concise rules section reference**

```md
## Runtime Rule Files

Repo-local runtime rule files may exist for IDE-specific steering:

- `.cursor/rules/`
- `.trae/rules/`

Keep them concise and aligned with `AGENTS.md`.
Do not treat them as canonical replacements for `AGENTS.md`.
```

- [ ] **Step 5: Update `README.md` with rule usage guidance**

```md
## Optional IDE Rule Files

This repo may also include small repo-local runtime rules for IDE-specific steering:

- `.cursor/rules/`
- `.trae/rules/`

These are supporting overlays only. `AGENTS.md` remains the canonical policy source.
```

- [ ] **Step 6: Run focused verification**

Run: `bash scripts/test.sh`
Expected: `OK`

- [ ] **Step 7: Commit**

```bash
git add .cursor/rules .trae/rules AGENTS.md README.md
git commit -m "feat: add minimal curated runtime rule overlays"
```

### Task 4: Record the POC outcome and next gaps

**Files:**
- Modify: `docs/ai/incubator/loops/github-issue-hourly/README.md`
- Modify: GitHub issue `#7` comment thread

- [ ] **Step 1: Add a short status section to the loop README**

```md
## First Run Status

- issue `#1`: clarification requested before implementation
- issue `#5`: first minimal rule-pack slice implemented on branch
```

- [ ] **Step 2: Comment on issue `#7` with the run result**

Run: `gh issue comment 7 --repo rexshihaoren/rexy_vibing_setup --body-file /tmp/issue7-status.md`
Expected: comment posted successfully

- [ ] **Step 3: Run final verification**

Run: `bash scripts/test.sh`
Expected: `OK`

- [ ] **Step 4: Commit**

```bash
git add docs/ai/incubator
git commit -m "docs: record loop poc first-run status"
```
