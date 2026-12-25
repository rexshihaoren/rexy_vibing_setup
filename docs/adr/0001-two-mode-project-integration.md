# Two-mode project integration

**Superseded on 2026-12-25** by docs/superpowers/specs/2026-12-25-per-machine-setup-design.md.

This repo serves two contexts only: personal projects and joint projects where the owner contributes. Joint projects use this repo as a non-invasive personal overlay, while personal projects may integrate it more deeply as a reusable base layer; in both cases, the target project's own `AGENTS.md` remains the project-owned policy entrypoint rather than this repo taking canonical ownership. Attach mode is persisted locally in `.agent-source`; rerunning `attach.sh` keeps that mode by default and changes it only when a new `--mode` is supplied.
