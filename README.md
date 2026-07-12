# rexy_vibing_setup

Minimal coding-agent setup for Codex, Trae, and Cursor.

## Scope

This repo is for two working contexts only:

- Personal projects you own
- Joint projects you participate in

It is not intended to be a team-wide policy repo for unrelated contributors.

## What This Repo Provides

- Canonical policy file: `AGENTS.md`
- Local attach metadata: `.agent-source`
- Canonical skills source: `docs/ai/skills/`
- Shared adapter generator: `scripts/generate_adapter.sh`
- Codex adapter generator: `scripts/generate_codex_adapter.sh`
- Trae adapter generator: `scripts/generate_trae_adapter.sh`
- Cursor adapter generator: `scripts/generate_cursor_adapter.sh`
- Per-project attach script: `scripts/attach.sh`
- Attach inspection script: `scripts/inspect_attach_target.sh`

## Defaults Included

- Intent-based skill auto-routing
- Caveman mode enabled by default
- Caveman safety exceptions and auto-resume behavior
- Model-agnostic skill protocol for Codex, DeepSeek, Gemini, Claude

Detailed policy and runtime resolution contract lives in `AGENTS.md`.

## Integration Modes

### Joint Projects

Use this repo as a personal overlay only.

- Do not take over project-owned policy
- Do not assume this repo's skills should become project-visible canonical skills
- Persist local attach metadata in `.agent-source`
- Prefer local runtime overlays such as `.agents/skills/`, `.cursor/skills/`, or `.trae/skills/`
- Prefer local ignore mechanisms such as `.git/info/exclude` over project `.gitignore` changes
- This mode favors local personal workflow over universal repo semantics

### Personal Projects

Use deeper repo-level integration, but keep the project as the owner of its own policy.

- The personal project should still own its root `AGENTS.md`
- Import or integrate this repo as a reusable base layer rather than treating this repo as the project's external policy authority
- Project-specific rules should live in the personal project's own `AGENTS.md`
- Persist local attach metadata in `.agent-source`

This split is recorded in:

- `CONTEXT.md`
- `docs/adr/0001-two-mode-project-integration.md`

## Recommended Usage

Keep one canonical clone on each machine:

```bash
git clone https://github.com/rexshihaoren/rexy_vibing_setup ~/rexy_vibing_setup
```

If you work inside this setup repo directly, generate the runtime adapter your agent expects:

```bash
cd ~/rexy_vibing_setup
./scripts/generate_codex_adapter.sh
```

Codex discovers repo-local skills from `.agents/skills/`. The canonical source remains `docs/ai/skills/`; `.agents/skills/`, `.cursor/skills/`, and `.trae/skills/` are generated adapters.

Attach into any project:

```bash
~/rexy_vibing_setup/scripts/attach.sh /absolute/path/to/target-repo --ide both
```

If the target repo has no persisted mode yet, `attach.sh` prompts once for:

- `personal`
- `joint`

Then it stores that choice in `.agent-source` for future runs.

Later reruns behave like update:

- rerun without `--mode` to keep persisted mode
- rerun with `--mode personal|joint` to replace persisted mode

Only Trae:

```bash
~/rexy_vibing_setup/scripts/attach.sh /absolute/path/to/target-repo --ide trae
```

Only Cursor:

```bash
~/rexy_vibing_setup/scripts/attach.sh /absolute/path/to/target-repo --ide cursor
```

Only Codex:

```bash
~/rexy_vibing_setup/scripts/attach.sh /absolute/path/to/target-repo --ide codex
```

Before attaching, decide which integration mode applies:

- Joint project: attach only a personal overlay
- Personal project: integrate this repo as a base layer into the project's own `AGENTS.md`

Inspect a target repo before attaching:

```bash
~/rexy_vibing_setup/scripts/inspect_attach_target.sh /absolute/path/to/target-repo
```

Default `attach.sh` behavior:

- Persist `.agent-source` with `mode`, `policy_source`, `skills_source`, and tracked `managed_paths`
- Add local ignore entries to `.git/info/exclude` when the target is a git repo
- Do not modify global agent config such as `~/.codex`, `~/.agents`, `~/.cursor`, or `~/.trae`; this setup is repo-scoped
- Abort if the target resolves to this setup repo itself
- In `joint` mode, leave root `AGENTS.md` untouched
- In `personal` mode, install root `AGENTS.md` only when absent
- Generate or refresh requested runtime adapters
- Detect ambiguous legacy files like `AGENT.md` and `CLAUDE.md`; ask before deleting in interactive runs and warn otherwise
- Reuse persisted mode on rerun unless `--mode` is supplied

- `.trae/skills/`
- `.cursor/skills/`
- `.agents/skills/`

These adapter directories should be ignored by git and not edited manually.
`.agent-source` is local attach metadata and should also stay untracked.

Longer-term direction:

- Joint projects use fast, non-invasive overlay behavior
- Personal projects support deeper integration without replacing the project's ownership of `AGENTS.md`

## Update Flow

Update canonical repo:

```bash
cd ~/rexy_vibing_setup
git pull
```

Re-attach into any project you want refreshed:

```bash
~/rexy_vibing_setup/scripts/attach.sh /absolute/path/to/target-repo --ide both
```

Change persisted mode during an update:

```bash
~/rexy_vibing_setup/scripts/attach.sh /absolute/path/to/target-repo --mode joint --ide both
```

## Direct Generator Usage

If you want to run generators directly:

```bash
./scripts/generate_codex_adapter.sh
./scripts/generate_trae_adapter.sh
./scripts/generate_cursor_adapter.sh
./scripts/generate_adapter.sh --runtime trae --target /absolute/path/to/target-repo
./scripts/generate_adapter.sh --runtime cursor --target /absolute/path/to/target-repo
./scripts/generate_adapter.sh --runtime codex --target /absolute/path/to/target-repo
./scripts/generate_codex_adapter.sh --target /absolute/path/to/target-repo
./scripts/generate_trae_adapter.sh --target /absolute/path/to/target-repo
./scripts/generate_cursor_adapter.sh --target /absolute/path/to/target-repo
```

Edit skills only in `docs/ai/skills/`. Agents should prefer that canonical path first, then fall back to `.agents/skills/`, `.cursor/skills/`, or `.trae/skills/` only when the canonical path is absent. Adapters are generated output.

## Optional IDE Rule Files

This repo may also include small repo-local runtime rules for IDE-specific steering:

- `.cursor/rules/`
- `.trae/rules/`

These are supporting overlays only. `AGENTS.md` remains the canonical policy source.

## Credits

This setup ports and adapts skills from Matt Pocock's repository:

- [mattpocock/skills](https://github.com/mattpocock/skills)
