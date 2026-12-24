---
name: subagent-delegation
invocation: user-invoked
description: Decide when and how to delegate work to sub-agents (parallel search, isolated long tasks) and how to brief them. Use for large exploratory searches, independent parallel workstreams, or context-heavy tasks that would flood the main context.
---

# Subagent Delegation

Sub-agents are for two things: **context isolation** and **parallelism**. They are not a default — a direct tool call is cheaper for simple, known work.

## 1. When to delegate

**Use a sub-agent when:**

- The task needs **many search/read steps** whose raw output you don't want in main context.
- You have **independent workstreams** that can run **in parallel**.
- A **stateless** agent can complete the task from a self-contained brief.

**Don't use when:**

- You already know the exact files/commands — just call the tool.
- The task needs your accumulated context or back-and-forth with the user.
- Steps are sequential and later steps depend on earlier results.

## 2. Briefing a sub-agent

Sub-agents do **not** see this conversation. The brief must be fully self-contained:

- **Goal** — one sentence.
- **Context** — relevant paths, prior decisions, constraints.
- **Task** — imperative and specific; state whether to write code or only research.
- **Output** — the exact shape you want back.
- **Verification** — how the agent checks its own work (commands to run).
- **Boundaries** — what NOT to touch.

## 3. Branch & merge hygiene

Delegated work follows the branch-per-issue model (see `git-workflow` for the full workflow). Subagent-specific rules:

- **Branch name** — `agent/<issue-id>-<slug>`.
- **Isolation** — sub-agent works entirely in its branch.
- **No merge** — sub-agent provides a diff or pushes the branch; the main agent reviews and merges.
- **Cleanup** — main agent deletes the branch after a successful merge.

## 4. Parallelism

- Launch independent agents in a **single message** (multiple tool calls) so they run concurrently.
- Give each a disjoint scope; avoid two agents editing the same files.

## 5. After

The result is not visible to the user — relay a concise summary yourself. Trust results unless something looks off.
