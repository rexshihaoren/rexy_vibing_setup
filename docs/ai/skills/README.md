# Portable Skills Standard

This directory is the canonical source for reusable agent skills in this repository.
It is model-agnostic and IDE-agnostic.
Repository-level policy/instruction canonical file is `AGENTS.md` at repo root.
Policy and runtime resolution contract lives in `AGENTS.md`.

## Scope

These skills are intended to be usable with Codex, DeepSeek, Gemini, and Claude, across Trae/Cursor/other agent runtimes.

## Skill Contract

Each skill lives at:

`docs/ai/skills/<skill-name>/SKILL.md`

Optional companion files (examples, templates, scripts) stay in the same directory.

## Available Skills

- `grill-me`
- `grill-with-docs`
- `tdd`
- `diagnose`
- `caveman`
- `zoom-out`
- `improve-codebase-architecture`

## Invocation Contract

For detailed skill and runtime resolution order, follow `AGENTS.md`.
This directory remains the canonical skill content location.

## Adapter Targets

- Canonical source: `docs/ai/skills/`
- Codex runtime target: `.agents/skills/`
- Trae runtime target: `.trae/skills/`
- Cursor runtime target: `.cursor/skills/`

Use these scripts to refresh runtime adapters from canonical source:

- `scripts/generate_codex_adapter.sh`
- `scripts/generate_trae_adapter.sh`
- `scripts/generate_cursor_adapter.sh`
