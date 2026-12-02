# Incubator Simplification — Competing Spec

**Status:** Accepted — Option C adopted 2026-12-03
**Date:** 2026-12-03
**Supersedes (accepted):** the automation half of commit `2706f23` and issue #9

## Problem

The shipped incubator design (`docs/ai/incubator/README.md`, commit `2706f23`)
introduced:

- per-artifact `RUNS.md` validation ledgers,
- a promotion gate (>=3 `worked` runs, no structural rewrite),
- a kill rule (>=3 failed/partial OR 30d stale -> `archive/`),
- issue #9: a proposed `scripts/incubator_status.sh` to enforce the above.

A rebuttal raised four concerns:

1. `worked` counts usage, not value.
2. The 30d rule punishes legitimately blocked work (e.g. the loop blocked on #8).
3. Loops promote to `docs/ai/loops/`, which does not exist — promotion is undefined.
4. A linter over a hand-maintained ledger is double bookkeeping; if the workflow
   needs a script to survive, it is too heavy.

This spec evaluates alternatives and recommends one.

## Options

### Option A — Shipped design (RUNS.md ledger + archive dir + automation script)

- Co-located `RUNS.md`; enforce via `scripts/incubator_status.sh` (issue #9).

### Option B — GitHub issues as the single state source

- One issue per incubator artifact, label `incubator`.
- Runs logged as issue comments; promotion/kill = close with label
  (`promoted` / `archived`).
- Stale detection = GitHub search: `label:incubator updated:<YYYY-MM-DD`.
- No `RUNS.md`, no `archive/`, no custom script.

### Option C — Co-located ledger, no custom automation (recommended)

- Keep `RUNS.md` co-located (portable, travels with the artifact on promotion).
- **Drop** the enforcement script (issue #9).
- Replace the rigid 30d rule with an explicit `blocked` status.
- Promotion review is the trigger, not a background counter.

## Comparison

| Criterion | A (shipped) | B (issues) | C (ledger, no script) |
|---|---|---|---|
| Single source of truth | repo + script | GitHub only | repo only |
| Portable / offline | yes | no | yes |
| Travels with artifact on promote | yes | no | yes |
| Automation cost | script + tests | free (GitHub search) | none |
| Blocked-work handling | weak (time-based) | label `blocked` | `blocked` status |
| Visibility in-repo | high | low | high |
| Maintenance | double bookkeeping | low | low |

## Recommendation

Adopt **Option C**.

Rationale:

- Keeps portability and co-location — the repo's stated purpose is
  model-agnostic, runtime-agnostic skills, so state belongs with the artifact,
  not in GitHub's database.
- Removes the weakest part: a linter policing a hand-updated ledger (#9). The
  script only exists because the ledger exists; removing enforcement removes the
  double bookkeeping.
- Fixes the blocked-work flaw: add an explicit `blocked` status; a blocked
  artifact does not decay.

Reject Option B: it trades the repo's portability for convenience the repo
explicitly does not want.

## Concrete changes (if accepted)

1. `docs/ai/incubator/README.md`:
   - Add `blocked` as a valid artifact status in `RUNS.md`.
   - Replace the "30d stale" absolute rule with: stale = no logged use for 30d
     **and** status is not `blocked`.
2. Close issue #9 as **not planned** (wontfix), referencing this spec.
3. Do **not** delete the `RUNS.md` files already added — they remain the ledger.
4. Define the loop promotion target before any loop is promoted: create
   `docs/ai/loops/README.md` with the loop contract, or fold loops into skills.

## Open questions

- Should `blocked` carry a link to the blocking issue? **Resolved: yes** (format
  `- YYYY-MM-DD | blocked | waiting on #<issue>`).
- Is `archive/` still needed without automation? **Resolved: yes** — keeps killed
  artifacts recoverable at zero cost.

## Out of scope

- Changing the 5 new incubator skills.
- Wiring incubator skills into runtime adapters (`scripts/generate_*_adapter.sh`).
