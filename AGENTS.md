# rexy_vibing_setup

The owner's skills and working rules, linked once per Mac into Codex, Claude Code, Cursor, Trae and DSH. It must work for the owner before it is made for anyone else.

## Layout
- `docs/ai/skills/<name>/SKILL.md`: the skills. Edit them here only.
- `skills.list`: which skills are linked, and where.
- `policy/personal.md`: working style for every project. Under 300 tokens.
- `scripts/setup.sh install|status|uninstall`: manages the links.
- `scripts/usage.py`: counts sessions that used each skill. Saves nothing.
- `docs/superpowers/`: designs and plans. Older ones are history.

## Rules
- Edits to a linked skill or the policy are live in every new session. Try changes in a git worktree; keep this clone on `main`.
- `setup.sh` may remove only links it owns and its own import file, never folders or anything else.
- Test with `bash scripts/test.sh`. Never point tests at the real home folder.
- Keep to bash 3.2 and Python's standard library.
- A skill needs only `name` and `description` in its header.
- This repo is public. Never commit secrets, tokens, or private details about the owner or their projects.
- Check a change before calling it done, and say what wasn't checked.
