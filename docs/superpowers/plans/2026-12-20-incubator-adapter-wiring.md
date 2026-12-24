# Incubator Adapter Wiring + RUNS.md Reclassification

**Date:** 2026-12-20
**Status:** Done (commit 15fdacb)

## Context

Five incubator skills (`code-review`, `git-workflow`, `writing-plans`, `browser-testing`, `subagent-delegation`) are listed in `AGENTS.md` as usable, but `generate_adapter.sh` only symlinks `docs/ai/skills/` — never `docs/ai/incubator/skills/`. The skill-resolution protocol in `AGENTS.md` also never mentions the incubator path. Result: incubator skills are invisible in attached repos and cannot be validated on real work.

Additionally, all five `RUNS.md` files contain a single entry marked `worked | Created initial skill definition.` A creation event is not a validation run, so the promotion gate (≥3 `worked` runs) is being gamed.

## Tasks

### Task 1: Wire incubator skills into runtime adapters
**Files:** modify `scripts/generate_adapter.sh`, `AGENTS.md`
- [x] Step 1: In `generate_adapter.sh`, after symlinking canonical skills, also symlink each item in `docs/ai/incubator/skills/` into the same target adapter directory (skip README.md, skip names that collide with canonical skills).
- [x] Step 2: Update `AGENTS.md` Skill Portability section to include `docs/ai/incubator/skills/` as a fallback resolution path.
- [x] Step 3: Run `scripts/test.sh`. Expected: `OK`.
- [x] Step 4: Commit.

### Task 2: Reclassify creation entries in RUNS.md
**Files:** modify `docs/ai/incubator/README.md`, 5 `RUNS.md` files
- [x] Step 1: Add `created` as a valid status in `docs/ai/incubator/README.md` RUNS.md section.
- [x] Step 2: Change all five creation entries from `worked` to `created`.
- [x] Step 3: Run `scripts/test.sh`. Expected: `OK`.
- [x] Step 4: Commit.

### Task 3: Log real-use validation of writing-plans
**Files:** modify `docs/ai/incubator/skills/writing-plans/RUNS.md`
- [x] Step 1: This plan doc was produced using the writing-plans skill on a real repo task — log it.
- [x] Step 2: Add a `worked` entry to writing-plans/RUNS.md with a one-line note.
- [x] Step 3: Run `scripts/test.sh`. Expected: `OK`.
- [x] Step 4: Commit.

## Extended scope (decided during this session)

The original plan was extended by a grill-me debate (2026-12-20) on the thesis
"coding-specific skills are unnecessary; only personal frequent-usage skills matter."

### Decisions

1. **Two-axis skill model (adopted from Matt Pocock):** split skills into
   **user-invoked orchestrators** (explicitly called by the user) and
   **model-invoked primitives** (agent auto-reaches for them). This was chosen
   over cutting coding skills outright — coding discipline is still needed, but
   as model-invoked primitives to avoid routing clutter.
   - user-invoked: caveman, grill-me, grill-with-docs, zoom-out,
     improve-codebase-architecture, git-workflow, writing-plans, subagent-delegation
   - model-invoked: tdd, diagnose, code-review, browser-testing

2. **Upgrade over the two-axis pattern: evidence-gated model-invoked promotion.**
   A model-invoked skill can only be promoted from incubator after it has
   `m >= 3` real invocations recorded in `.agent-skill-usage.json`. This prevents
   "zombie" primitives that are listed as model-invoked but never fire.

3. **Runtime-agnostic usage tracking:** `.agent-skill-usage.json` at repo root
   (gitignored) records `{skill: {u, m, t}}`. Classification rule:
   `u+m >= 5` → user-invoked if `u/(u+m) > 0.5`, else model-invoked; below 5,
   fall back to frontmatter `invocation`. Works on Codex, Claude, Trae, DSH,
   Hermes (no runtime hooks — relies on AGENTS.md instruction).

4. **Personalized skill bench (`bench/`):** paired-delta methodology from
   SWE-Skills-Bench (arXiv 2603.15401), but harness-aware — tests each skill
   against this repo's own tasks + verifiers, not arbitrary repos.
   `bench/run.sh <skill>` runs with/without the skill and records the delta in
   `bench/scores.json`. General SWE-Skills-Bench scores don't transfer because
   skills like grill-with-docs depend on CONTEXT.md.

### Rationale

- SWE-Skills-Bench found 92/98 skills had no significant effect on general
  repos; helpful ones supplied procedures the agent omits by default.
- The two-axis split reduces routing clutter while keeping discipline primitives.
- The usage file + promotion gate is the one genuine upgrade over the
  Pocock pattern — it empirically tests whether a model-invoked skill fires.

### Result

All changes shipped in commit `15fdacb` on branch `feat/loop-poc-clear-issues`:
54 files, +446 lines. `scripts/test.sh` passes.
