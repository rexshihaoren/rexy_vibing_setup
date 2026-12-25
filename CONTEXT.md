# Terms

**Clone**: the one copy of this repo on the Mac that the links point to. It stays on `main`.

**Linked skill**: a skill named in `skills.list`, so agents see it in every project. The other skills stay in the repo unused.

**Shared folder**: `~/.agents/skills`, read by Codex, Cursor, Trae and DSH. Claude Code reads `~/.claude/skills` instead.

**Personal policy**: `policy/personal.md`, the owner's working style in every project.

**Project policy**: a project's own `AGENTS.md` or `CLAUDE.md`. It wins when it conflicts with the personal policy, and this setup never writes to it.

**Conflict**: something this setup didn't create, sitting where a link should go. It is reported and left alone.
