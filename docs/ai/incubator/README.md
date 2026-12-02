# AI Incubator

Staging area for AI workflow artifacts that are not canonical yet.

Two kinds are incubated here: reusable **skills** and **loops**.
Promotion moves a validated artifact to its canonical home; failed or stale
artifacts are archived.

## Kinds

- **skill** — a reusable, intent-invokable prompt artifact (`SKILL.md` plus
  optional companion files). Canonical home: `docs/ai/skills/<name>/`.
- **loop** — a repeatable agent runbook (`README.md` defining the loop flow plus
  optional companion scripts). Canonical home: `docs/ai/loops/<name>/`.

## Layout

```
docs/ai/incubator/
├── README.md       # this workflow doc
├── skills/<name>/  # pre-canonical skills
├── loops/<name>/   # pre-canonical loops
└── archive/<name>/ # killed or stale artifacts, kept for reference
```

Each artifact lives in its own directory and carries a `RUNS.md` validation log.

## RUNS.md

One line per use:

```
- YYYY-MM-DD | worked|partial|failed | <one-line note>
```

Record reviews the same way:

```
- YYYY-MM-DD | review | <promote|extend|archive> + reason
```

Mark an artifact `blocked` when it is waiting on an external dependency, and link
the blocker. Blocked artifacts do not decay:

```
- YYYY-MM-DD | blocked | waiting on #<issue>
```

## Lifecycle

1. **Incubate** — add the artifact under `skills/<name>/` or `loops/<name>/`
   with a `RUNS.md`.
2. **Validate** on real repo work; log every use in `RUNS.md`.
3. **Promote** once the artifact qualifies (see Promotion Gate).
   - skill -> move to `docs/ai/skills/<name>/`
   - loop  -> move to `docs/ai/loops/<name>/`
   - `RUNS.md` moves with the artifact as provenance.
4. **Archive** when the artifact has **>=3 failed/partial runs** OR **no logged
   use for 30 days** while not `blocked`.
   - move to `docs/ai/incubator/archive/<name>/`
   - a `blocked` entry (or a dated `review` entry) restarts the stale window, so
     an artifact waiting on an external dependency stays active.

## Promotion Gate

An artifact may be promoted only when it has:

- **>=3 `worked` runs** in `RUNS.md`, and
- **no structural rewrite** since the first run, and
- a `review` entry recording the promote decision.

## Related

- Implementation plans: `docs/superpowers/plans/`
- Design specs: `docs/superpowers/specs/`
