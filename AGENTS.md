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

Runtime adapters may mirror from canonical source, for example:

- Codex runtime path: `.agents/skills/`
- Trae runtime path: `.trae/skills/`
- Cursor runtime path: `.cursor/skills/`

Use these skills when relevant:

- `grill-me`
- `grill-with-docs`
- `tdd`
- `diagnose`
- `caveman`
- `zoom-out`
- `improve-codebase-architecture`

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
2. Read `docs/ai/skills/<skill-name>/SKILL.md` if it exists.
3. Otherwise read `.agents/skills/<skill-name>/SKILL.md` if it exists.
4. Otherwise read `.cursor/skills/<skill-name>/SKILL.md` if it exists.
5. Otherwise read `.trae/skills/<skill-name>/SKILL.md` if it exists.
6. Apply that skill as task workflow guidance.
7. Load any companion files referenced by that skill.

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
