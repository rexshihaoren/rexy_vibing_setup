# Agent Standard (Single Source Of Truth)

This file is the canonical agent instruction for this repository.

## Objectives

- Make safe, minimal, high-signal changes.
- Prefer clarity over cleverness.
- Keep one source of truth for process and conventions.

## Repo Scope

This repo is intended for:

- Personal projects owned by the repo owner
- Joint projects where the repo owner is a contributor

It is not intended to act as a universal team policy repo for all contributors.

Integration modes:

- Joint projects use this repo as a non-invasive personal overlay
- Personal projects may integrate this repo more deeply, but the personal project should still own its root `AGENTS.md`

## Working Style

- Understand first, then edit.
- Prefer small, reversible changes.
- Do not modify unrelated files.
- Keep configuration minimal and avoid redundant definitions.

## Code Change Rules

- Follow existing project style and structure.
- Avoid introducing new dependencies unless clearly justified.
- Update documentation when behavior or workflow changes.
- Run focused verification relevant to changed files.

## Skills

This repo stores reusable skills in a model-agnostic canonical location:

- `docs/ai/skills/`

Runtime adapters are absolute symlinks to this canonical source, for example:

- Codex runtime path: `.agents/skills/`
- Trae runtime path: `.trae/skills/`
- Cursor runtime path: `.cursor/skills/`

Skill performance is measured by a personalized bench in `bench/` (paired-delta
methodology, based on SWE-Skills-Bench). Each skill's score is stored in
`bench/scores.json`. Run `bash bench/run.sh <skill>` to (re)score a skill.

### Invocation Axes

Each skill declares `invocation` in its frontmatter:

- **user-invoked** — explicitly requested by the user (orchestrators). Low routing cost.
- **model-invoked** — the agent auto-reaches for it when the task fits (primitives). Must earn its place via logged real-use runs.

**User-invoked:**

- `grill-me`
- `grill-with-docs`
- `caveman`
- `zoom-out`
- `improve-codebase-architecture`
- `git-workflow` (incubator)
- `writing-plans` (incubator)
- `subagent-delegation` (incubator)

**Model-invoked:**

- `tdd`
- `diagnose`
- `code-review` (incubator)
- `browser-testing` (incubator)

A model-invoked skill may only be promoted to canonical after ≥3 logged real-use runs prove it actually fires and adds value. See `docs/ai/incubator/README.md`.

## Loops

This repo stores reusable agent loops in a model-agnostic canonical location:

- `docs/ai/loops/`

A loop is a repeatable runbook (`README.md` plus optional companion scripts).
See `docs/ai/loops/README.md` for the loop contract.

## Incubator

Skills and loops incubate in `docs/ai/incubator/` before promotion:

- `skills/<name>/` and `loops/<name>/`, each with a `RUNS.md` validation log
- promote at >=3 `worked` runs; archive at >=3 failed/partial or 30 days idle
- mark `blocked` (waiting on an external dependency) to suspend the idle rule

See `docs/ai/incubator/README.md` for the full lifecycle.

## Runtime Rule Files

Repo-local runtime rule files may exist for IDE-specific steering:

- `.cursor/rules/`
- `.trae/rules/`

Keep them concise and aligned with `AGENTS.md`.
Do not treat them as canonical replacements for `AGENTS.md`.

## Skill Portability

These skills are intended to work regardless of model family (Codex, DeepSeek, Gemini, Claude) by using a neutral prompt contract.

Portable protocol:

1. Resolve requested skill from user intent or explicit name.
2. Read from the native runtime path (e.g., `.trae/skills/` for Trae) if it exists.
3. Otherwise fall back to other known runtime paths (`.cursor/skills/`, `.agents/skills/`).
4. Otherwise read from canonical `docs/ai/skills/` or incubator `docs/ai/incubator/skills/` if it exists.
5. Apply that skill as task workflow guidance.
6. Load any companion files referenced by that skill.
7. **Log usage** — after applying any skill, update `.agent-skill-usage.json`: increment `u` if the user explicitly requested it, else increment `m`. This file is repo-local and gitignored; no human needs to read it.

### Usage-based invocation classification

`.agent-skill-usage.json` is the single source of truth for whether a skill behaves as user-invoked or model-invoked. Frontmatter `invocation` is only the cold-start default.

Format (compact JSON, one line):

```
{"<skill>":{"u":<int>,"m":<int>,"t":"YYYY-MM-DD"}, ...}
```

- `u` — user-invoked count (user explicitly named or directly triggered the skill)
- `m` — model-invoked count (agent auto-selected it during a task)
- `t` — date of last use

Classification rule (applied before routing):

- If `u + m >= 5`: `u / (u + m) > 0.5` → user-invoked; otherwise model-invoked.
- If `u + m < 5`: use the skill's frontmatter `invocation` as the default.

This file is portable across all runtimes (Codex, Claude, Trae, DSH, Hermes, etc.) because every agent reads `AGENTS.md` and follows this protocol. No runtime-specific hooks are required.

Local attach metadata:

- `.agent-source` persists local attach mode and canonical source paths for one target clone
- `mode=personal|joint`
- `policy_source=<absolute path to AGENTS.md>`
- `skills_source=<absolute path to docs/ai/skills>`
- rerun `attach.sh` without `--mode` to keep persisted mode
- rerun `attach.sh --mode personal|joint` to update persisted mode

## Default Skill Behavior

- Use intent-based auto-routing by default (not explicit-name-only mode).
- Enable `caveman` response style by default.
- Allow explicit user override at any time.

### Caveman Safety Exceptions

Temporarily disable caveman mode for:

- Security warnings
- Destructive or irreversible action confirmations
- Ambiguous multi-step instructions where brevity may cause misread
- Any direct user request for clarification

After the clear/safe section is complete, auto-resume caveman mode.

Sync adapter targets from canonical source with:

- `scripts/generate_adapter.sh`
- `scripts/generate_codex_adapter.sh`
- `scripts/generate_trae_adapter.sh`
- `scripts/generate_cursor_adapter.sh`

## Attach Modes

`attach.sh` chooses one mode per target repo clone:

- `joint`: write `.agent-source` and runtime overlays only; leave root `AGENTS.md` untouched
- `personal`: write `.agent-source`, runtime overlays, and install root `AGENTS.md` only when absent
- later reruns reuse `.agent-source` unless a new `--mode` is supplied

## Priority Order

When instructions conflict, follow this order:

1. Direct user request
2. Safety and non-destructive behavior
3. This file (`AGENTS.md`)
