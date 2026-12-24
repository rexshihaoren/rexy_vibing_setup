# Incubator Adapter Wiring + RUNS.md Reclassification

**Date:** 2026-12-20
**Status:** In progress

## Context

Five incubator skills (`code-review`, `git-workflow`, `writing-plans`, `browser-testing`, `subagent-delegation`) are listed in `AGENTS.md` as usable, but `generate_adapter.sh` only symlinks `docs/ai/skills/` — never `docs/ai/incubator/skills/`. The skill-resolution protocol in `AGENTS.md` also never mentions the incubator path. Result: incubator skills are invisible in attached repos and cannot be validated on real work.

Additionally, all five `RUNS.md` files contain a single entry marked `worked | Created initial skill definition.` A creation event is not a validation run, so the promotion gate (≥3 `worked` runs) is being gamed.

## Tasks

### Task 1: Wire incubator skills into runtime adapters
**Files:** modify `scripts/generate_adapter.sh`, `AGENTS.md`
- [ ] Step 1: In `generate_adapter.sh`, after symlinking canonical skills, also symlink each item in `docs/ai/incubator/skills/` into the same target adapter directory (skip README.md, skip names that collide with canonical skills).
- [ ] Step 2: Update `AGENTS.md` Skill Portability section to include `docs/ai/incubator/skills/` as a fallback resolution path.
- [ ] Step 3: Run `scripts/test.sh`. Expected: `OK`.
- [ ] Step 4: Commit.

### Task 2: Reclassify creation entries in RUNS.md
**Files:** modify `docs/ai/incubator/README.md`, 5 `RUNS.md` files
- [ ] Step 1: Add `created` as a valid status in `docs/ai/incubator/README.md` RUNS.md section.
- [ ] Step 2: Change all five creation entries from `worked` to `created`.
- [ ] Step 3: Run `scripts/test.sh`. Expected: `OK`.
- [ ] Step 4: Commit.

### Task 3: Log real-use validation of writing-plans
**Files:** modify `docs/ai/incubator/skills/writing-plans/RUNS.md`
- [ ] Step 1: This plan doc was produced using the writing-plans skill on a real repo task — log it.
- [ ] Step 2: Add a `worked` entry to writing-plans/RUNS.md with a one-line note.
- [ ] Step 3: Run `scripts/test.sh`. Expected: `OK`.
- [ ] Step 4: Commit.
