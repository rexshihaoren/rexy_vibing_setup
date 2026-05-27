# Personal Agent Overlay Distribution

This repository defines how one reusable coding-agent setup is applied across the owner's personal projects and joint projects. It exists to keep the base policy and skills portable without assuming every target repo wants the same level of integration.

## Language

**Joint project mode**:
This repo is attached as a personal overlay without becoming the target project's canonical policy.
_Avoid_: shared policy mode, project takeover

**Personal project mode**:
This repo is used as a reusable base layer, while the personal project's own `AGENTS.md` remains the project-owned entrypoint.
_Avoid_: external policy authority, repo takeover

**Personal overlay**:
Local runtime files and setup that support one contributor's workflow without changing project-owned canonical policy.
_Avoid_: project standard, shared team policy

**Persisted mode**:
The locally stored attach choice in `.agent-source` that `attach.sh` reuses until a new `--mode` is supplied.
_Avoid_: inferred mode, one-time prompt only

**Project-owned policy**:
The target repository's own root `AGENTS.md` and project-specific instructions.
_Avoid_: imported base layer, overlay metadata

## Relationships

- **Joint project mode** uses a **Personal overlay** and avoids replacing **Project-owned policy**
- **Personal project mode** may import this repo as a base layer, but the target repo still owns **Project-owned policy**
- A **Personal overlay** supports one contributor's workflow and does not imply team-wide adoption
- A **Persisted mode** controls how later attach updates behave for one local target clone

## Example dialogue

> **Dev:** "Should this repo replace the joint project's `AGENTS.md` so my tools work the same everywhere?"
> **Domain expert:** "No — use a **Personal overlay** in a **Joint project mode**. Only a **Personal project mode** should integrate this repo more deeply, and even then the project keeps its own `AGENTS.md`."

## Flagged ambiguities

- "canonical" was used to mean both this repo's reusable base and the target repo's root policy — resolved: the target repo still owns **Project-owned policy**.
- "update" could mean keep current mode or replace it — resolved: rerun without `--mode` keeps **Persisted mode**; rerun with `--mode` updates it.
