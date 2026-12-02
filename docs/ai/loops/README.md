# Portable Loops Standard

Canonical source for reusable agent loops in this repository.
Model-agnostic and IDE-agnostic, like `docs/ai/skills/`.

## Scope

A **loop** is a repeatable agent runbook: a `README.md` defining the flow, plus
optional companion scripts. It differs from a skill (a single intent-invokable
prompt) by being a multi-step, stateful process.

## Loop Contract

Each loop lives at:

`docs/ai/loops/<loop-name>/README.md`

Optional companion scripts (e.g. `*.sh`) stay in the same directory.

## Promotion

Loops incubate in `docs/ai/incubator/loops/<name>/` and promote here only after
meeting the incubator promotion gate (`docs/ai/incubator/README.md`).

## Available Loops

- (none promoted yet)
