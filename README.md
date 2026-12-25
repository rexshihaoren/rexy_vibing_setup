# rexy_vibing_setup

My coding-agent skills and working rules, set up once per Mac. Every project gets them in Codex, Claude Code, Cursor, Trae and DSH, and nothing is written into the projects.

I built this for myself first, so it assumes my machine and my tools.

## Commands

```bash
scripts/setup.sh install      # make the links match skills.list; safe to run again
scripts/setup.sh status       # show what's linked, missing, broken or in conflict
scripts/setup.sh uninstall    # remove only this setup's links and import file
scripts/usage.py              # sessions that used each skill, last 30 and 90 days
scripts/test.sh               # tests, in a temporary home folder
```

`install` never overwrites anything it didn't create. It lists what needs attention and exits with an error.

## What goes where

| Source | Goes to | Used by |
|---|---|---|
| Skills in `skills.list` | `~/.agents/skills` | Codex, Cursor, Trae, DSH |
| Skills marked `both` | `~/.claude/skills` | Claude Code |
| `policy/personal.md` | `~/.codex/AGENTS.override.md` | Codex |
| `policy/personal.md` | `~/.agents/AGENTS.md` | DSH |
| `policy/personal.md` | An import line in `~/.claude/CLAUDE.md` | Claude Code |

Cursor and Trae have no file for personal rules. Paste `policy/personal.md` into their settings, and again after editing it.

## Everyday use

- **Edit a skill or the rules:** save the file. New sessions use it straight away, so keep this clone on `main` and try experiments in a git worktree.
- **Add or drop a skill:** edit `skills.list`, then run `install`.
- **Moved this folder:** run `install` from the new place.
- **A cloud agent needs a skill:** commit that one skill to that project. Cloud agents can't see this Mac.

The reasoning is in [the design](docs/superpowers/specs/2026-12-25-per-machine-setup-design.md).

## Credits

The skills are adapted from [mattpocock/skills](https://github.com/mattpocock/skills).
