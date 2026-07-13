# Loop Run Records Design

## Summary

Issue `#8` adds durable run records and executor markers to the GitHub issue loop POC so the loop can explain what happened without relying on interactive chat handoff. Each run writes one markdown record to `docs/ai/incubator/runs/` and marks whether it ran as `trae-cloud`, `interactive`, or `unknown`.

This design keeps the current issue classification and branch-per-issue flow unchanged. It adds an observability layer around the loop rather than replacing the existing worktree helper or issue state machine.

## Goals

- create one durable record per loop run
- identify whether a run executed in Trae Cloud or interactive mode
- let later issue work on `#1` and `#5` reuse the same run ledger
- support unattended execution with minimal operator input
- make it possible to link each run to the comment posted on issue `#7`

## Non-Goals

- scheduled hourly polling
- parallel multi-solver execution
- adversarial judge selection
- automatic issue closure
- replacing the current issue worktree helper

## Design Principles

- prefer automatic evidence over operator narration
- keep the first slice shell-friendly and repo-local
- record partial progress even when a run fails
- make local simulation easy without forcing flags in normal use

## Proposed Architecture

Add a small run-recorder helper that is called at the start of a loop run. The helper creates a run id, resolves the executor marker, snapshots the run boundary metadata, and initializes a markdown record file. The loop updates that record as it classifies issues, posts comments, and starts implementation branches.

The loop remains the system of action. The run record becomes the system of evidence.

## Components

### 1. Run Recorder Helper

Add one focused shell helper, tentatively `scripts/loop_run_record.sh`, with responsibilities limited to:

- generate `run_id`
- resolve `executor`
- create the run record path
- write initial metadata
- append structured sections as the run progresses

The helper should expose small subcommands or modes such as:

- `start`
- `append`
- `finish`

This keeps the interface simple enough for shell-based loop scripts and future wrappers.

### 2. Run Record Files

Each run writes one file at:

`docs/ai/incubator/runs/YYYY-MM-DDTHHMMSSZ-<run_id>.md`

Timestamp uses UTC in ISO-like compact form so lexical sort matches run order. `run_id` should be short, filesystem-safe, and unique within a day. A timestamp-only suffix is acceptable for the first slice if uniqueness stays deterministic.

### 3. Loop Integration Points

The loop should update the run record at these points:

- when the run starts
- after the issue snapshot boundary is fixed
- after each issue is classified
- after each clarification comment is posted
- after each issue worktree is created
- when a summary comment is posted to issue `#7`
- when the run finishes or aborts

## Data Model

Each run record should contain these sections in markdown:

### Header

- `run_id`
- `started_at`
- `finished_at` when available
- `status=running|completed|failed`
- `executor=trae-cloud|interactive|unknown`
- `repo_root`
- `branch`
- `head_commit`

### Run Boundary

- issue snapshot source
- issue numbers included in the run boundary
- count of issues in scope

### Actions

One entry per meaningful action, for example:

- classified issue `#1` as `needs-clarification`
- posted clarification comment for issue `#1`
- created worktree for issue `#5`
- posted run summary comment to issue `#7`

Each action line should include a timestamp and a short result.

### GitHub Links

When available, store:

- issue comment URL for clarification comments
- issue `#7` summary comment URL for the run

If a comment step fails, record the failure inline rather than leaving the section absent.

## Executor Detection

The default mode is unattended self-detection.

Resolution order:

1. explicit override flag or environment variable used only for tests and wrappers
2. known Trae Cloud environment markers
3. fallback to `interactive`
4. use `unknown` only when the runtime is ambiguous and neither cloud nor interactive can be asserted safely

The first implementation should support a narrow detection contract rather than guessing from many weak signals. The loop should centralize this logic in one place so future cloud executor changes only touch one helper.

Because the current repo does not yet define a stable Trae Cloud environment contract, the helper should support a small set of explicitly documented markers and make that list easy to update.

## Failure Handling

Run records must be durable even on partial failure.

- `start` writes the file before issue processing begins
- each append operation should be atomic enough for shell use
- `finish` should mark `completed` or `failed`
- if the process exits unexpectedly, the file should still show a partially useful trail

Failure to post a GitHub comment must not erase the run record. Instead, the record should capture the failed step and any available stderr summary.

## Testing Strategy

Add focused shell-based verification in `scripts/test.sh` for:

- run record helper file creation
- executor resolution defaults
- explicit override behavior for tests
- expected record path naming
- append and finish behavior
- survival of partial records when a simulated step fails

Keep tests deterministic by injecting fixed timestamps and executor overrides where needed.

## Documentation Updates

Update the incubator loop docs to describe:

- the run record directory
- the executor marker meanings
- the expectation that each run links back to issue `#7`

The docs should describe the loop as self-reporting so later issues can rely on repo artifacts instead of chat transcripts.

## Open Decisions Resolved By This Design

- executor attribution should not require manual narration
- local development should not require passing a flag every run
- tests may use explicit overrides to simulate cloud execution
- the run record format should be markdown first, not JSON first, because the POC is optimized for inspectability

## Implementation Slice

The first implementation for `#8` should:

1. add the run record helper
2. add the `docs/ai/incubator/runs/` directory contract
3. wire the helper into the current loop POC entry flow
4. write `executor` and per-run issue actions
5. record the issue `#7` summary comment URL when posted
6. add focused verification in `scripts/test.sh`

This is intentionally enough to support unattended loop engineering evidence for later issue work without taking on scheduling or orchestration yet.
