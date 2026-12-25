# Per-machine setup: design

**Status:** Approved by the owner on 2026-12-25
**Date:** 2026-12-25
**Replaces:** ADR 0001 (attaching per project), the usage log and skill classification in `AGENTS.md`, the incubator and the bench

## Intent

Edit a skill once and have it work in every project and every agent on this Mac, with nothing to attach, refresh or log by hand.

Today each project gets its own copy of everything. The attached projects all hold old copies, new projects get nothing, and Claude Code isn't supported. Agents are also asked to keep records, and they mostly don't.

**Principle (the owner's):** something must work for me before it can be used by other people. So this is built for one person on one Mac. Options, packaging and docs for other people wait until the owner has used it in real work and chooses to share it.

**Goals**

1. Set up once per machine. After that, editing a skill or the policy takes effect in new sessions without running anything. The exceptions are listed under Personal policy.
2. The setup writes nothing into projects, so joint repos stay untouched.
3. Low cost per session: few skills, a short policy, no added steps, faster shell start.
4. Decide which skills to keep from real use.

**Non-goals**

- New skills, rules or loops.
- Making the setup work for other people, for now.
- Custom logic that picks skills. Each agent already does that; this design helps by keeping the list short and the names clear.
- Cloud agents. They only see committed files. If a personal project needs a skill in the cloud, commit that one skill to that project then.

**It has failed if** it deletes or overwrites something it didn't create, needs regular care, or slows sessions down.

## Approaches considered

| Approach | For | Against |
|---|---|---|
| **A. Links from the clone into each agent's personal folder (chosen)** | Edits are live everywhere | A small script to maintain; links follow whichever branch the clone is on |
| B. Vercel's `skills` tool | No script of our own | It copies, so every edit needs a reinstall, and it can't install the policy |
| C. A Claude Code plugin | Easy to share | Claude Code only |
| D. Keep attaching per project | Can differ by project | This is how the copies went stale |

The owner chose per machine over per project. Choosing A over B and C is the author's call.

## Design

### 1. Skills

`scripts/setup.sh` has three commands:

```
setup.sh install      make the links match skills.list; safe to run again
setup.sh status       show what's linked, missing, broken or in conflict
setup.sh uninstall    remove only this setup's links and import file
```

It reads `skills.list`, which starts with four skills:

| Skill | `~/.agents/skills` (Codex, Cursor, Trae, DSH) | `~/.claude/skills` (Claude Code) |
|---|---|---|
| `caveman` | yes | yes |
| `tdd` | yes | no |
| `grill-me` | yes | yes |
| `diagnose` | yes | no |

These are the four the owner uses most.

DSH is the DeepSeek desktop agent.

- `tdd` and `diagnose` are left out of Claude Code because the Superpowers plugin already does both jobs in the desktop app, where the owner mostly works. The terminal version doesn't have that plugin. To cover it, add them to the list.
- `grill-with-docs`, `zoom-out` and `improve-codebase-architecture` stay in the repo but aren't linked. They are rarely used. Adding a line to `skills.list` and running `install` brings one back.
- The custom `invocation:` key is removed from every skill, because no agent reads it.
- The `caveman` description becomes "Use only when the user asks for caveman mode", because the policy now carries the everyday terse style.

**Safety rules**

- A link belongs to this setup only if its target path is the same-named skill, or the policy file, inside this clone. That holds even if the target is currently missing.
- **If the clone moved:** a link whose target ends in `docs/ai/skills/<name>` or `policy/personal.md`, in a clone folder that no longer exists, is replaced by `install`, which prints the old path. `uninstall` leaves such links alone and reports them. A link into another clone that still exists is a conflict.
- `install` also removes this setup's links for skills no longer in `skills.list`, and reports each one. `status` and `uninstall` check the folders themselves, not just the list.
- Everything else is left alone: real folders, files, and links pointing elsewhere. `install` reports the conflict, finishes the rest and exits with an error.
- The script only ever removes links and the one import file described below. It never deletes a folder.
- It never touches `~/.claude/skills/synced`, which Claude manages, or any project file.
- It refuses to install from a git worktree (a second checkout of the same repo), because its links would break when the worktree is removed.

**Branch rule.** The clone stays on `main`; skill experiments happen in a worktree. `status` warns when the clone is on another branch or has uncommitted skill or policy changes.

### 2. Personal policy

`AGENTS.md` does two jobs today: the owner's working style, and instructions for this repo. They split.

**`policy/personal.md`** applies in every project and stays under 300 tokens:

```markdown
# Personal working style
A project's own AGENTS.md or CLAUDE.md wins on conflict.

## Work
- Understand first, then edit. Make the smallest change that solves the problem; leave unrelated files alone.
- Follow the project's style. No new dependency without a clear reason.
- Run the smallest check that proves the change. Report what was and wasn't checked.
- Update docs when behavior changes.
- Ask before destructive or irreversible actions. Never print or commit secrets.

## Chat replies
- Terse by default: drop articles, filler, pleasantries and hedging; fragments are fine. Keep technical terms, code and quoted errors exact.
- Use full sentences for security warnings, irreversible actions, steps that could be misread, and anything I ask you to clarify.
- "normal mode" turns this off for the session.
- Files, commits and pull requests always use normal prose.
```

| Agent | How it gets the policy | After an edit |
|---|---|---|
| Codex | `~/.codex/AGENTS.override.md` links to it | Automatic |
| DSH | `~/.agents/AGENTS.md` links to it | Automatic |
| Claude Code | `~/.claude/CLAUDE.md` holds one line importing it | Automatic |
| Cursor | Pasted once into User Rules | Paste again |
| Trae | Pasted once into its personal rules | Paste again |

- **Codex:** the override file makes Codex ignore `~/.codex/AGENTS.md`. That file belongs to RTK, a tool that shortens command output, and holds one import line that Codex doesn't expand, so nothing that works today is lost. RTK's hook is separate and keeps running. `status` warns if anything else appears in that file.
- **Claude Code:** the file is created only if absent. If one exists, `install` prints the line to add. `uninstall` removes the file only if that line is still all it contains. If the clone moved and the old import is all the file contains, `install` rewrites it; otherwise it prints the line to replace. `status` reports a broken import. It's an import, not a link, so notes Claude saves there don't end up in this public repo.
- A written style rule can still lose to an agent's own style instructions.

**`AGENTS.md`** becomes this repo's own instructions, under 400 tokens instead of about 1,650. A `CLAUDE.md` containing `@AGENTS.md` is added, because terminal Claude Code ignored a lone `AGENTS.md` in every test. `.cursor/rules/` and `.trae/rules/` are deleted. Both agents already read `AGENTS.md`, so the rules' points on secrets, checking work and reporting gaps move there.

### 3. Usage count

`scripts/usage.py` reads the logs Codex and Claude Code already write and prints the number of sessions that used each skill in the last 30 and 90 days.

- It runs only when asked, and saves nothing.
- It prints how far back each agent's logs go.
- It lists Cursor, Trae and DSH as "not measured", never as zero, and makes no recommendations.
- It counts sessions, not log lines, because Claude Code records each use about three times. It ignores sessions run inside this repo and never prints message text.

### 4. What gets removed

Git history keeps all of it except `.agent-skill-usage.json`, which was never committed. It held two entries.

| Removed | Why |
|---|---|
| `attach.sh`, the four `generate_*` scripts, `inspect_attach_target.sh`, `lib/attach_common.sh` | Replaced by `setup.sh`. The current version deletes a team's own skills when attached to a joint repo |
| `bench/` | It has never produced a score. A fair version would need paid runs, and could only test Claude Code, while these skills are mostly used in Codex. To judge a skill, try the same real task with and without it |
| `docs/ai/incubator/` | A skill is either in `docs/ai/skills/` or deleted. The five in it were never installed |
| `docs/ai/loops/` and `loop_issue_worktree.sh` | One run, in July, and blocked since |
| `.agent-skill-usage.json` and its rules | Two entries in total. Replaced by `usage.py` |

ADR 0001 gets a line saying this document replaces it. `README.md` and `CONTEXT.md` are updated to match.

### 5. Tests

`scripts/test.sh` is rewritten. It copies the repo into a temporary folder, uses a temporary home folder, and never touches the real one. It covers:

- a fresh install, then a second one that changes nothing
- a real folder, a file and a link pointing elsewhere, each already using a needed name, for skills and policy files
- a skill dropped from `skills.list`, whose link is removed
- a clone that moved, including the Claude Code import, and a second clone whose links are left alone
- an existing `CLAUDE.md`, and one edited after install
- uninstall leaving everything else exactly as it was, apart from empty folders `install` had to create
- refusing to install from a worktree
- `usage.py` on small made-up logs, including repeated lines for one use
- the token limits for the policy and `AGENTS.md`, estimated as characters divided by four

## Order of work

Work can stop after any step.

**1. Speed up the shell.** Load the slow parts of the owner's shell profile only in interactive shells, so agents' commands start faster. This edits personal files, so the owner sees the exact change first. Measure before and after.

**2. Build** sections 1, 2, 4 and 5, then run these live checks:

| Check | If it fails |
|---|---|
| Codex, Claude Code (desktop) and DSH each use a linked skill and follow the policy | Fix it before step 3 |
| Cursor uses a linked skill | Same |
| Trae's agent uses a linked skill | Report it and let the owner choose. Trae's settings screen follows links, but its agent is unproven |

Build on `feat/loop-poc-clear-issues`, merge to `main` through a pull request, and switch the clone to `main`. Then run `install` for real and do the live checks.

**3. Clean up the four projects** that hold old copies, one at a time, each with the owner's go-ahead. The details are kept outside this repo. Remove a file only if its content matches a version in this repo's history or a README the old script generated. Tracked files go in a commit on a new branch from the latest `origin/main`, through a pull request. Unfinished work and unpushed commits are left alone.

**4. Build the usage count** (section 3). The owner asked for this straight away, so it ships with step 2.

## Done when

- A new project gets the linked skills in Codex, Claude Code, Cursor and DSH with no setup, and in Trae if its live check passes.
- An edit to a skill in the clone shows up in a new session with no command run.
- The four existing projects' `main` branches contain no copies from this repo, and the untracked copies are gone.
- `install` then `uninstall` leaves everything that was there before unchanged. Empty folders it had to create may remain.
- No agent is asked to log anything.
- The tests pass in under 30 seconds.

## Left to the builder

Script internals, the `skills.list` format and the report layout. Limits: the bash 3.2 that ships with macOS, Python's standard library, no new dependencies. Codex's older logs are zstd-compressed, which needs Python 3.14; on older versions, `usage.py` says how many files it skipped.

## Appendix: evidence

| Fact | How it was checked |
|---|---|
| Codex loads linked skills from `~/.agents/skills` | Ran both installed versions against a test home folder |
| Codex reads a linked `AGENTS.override.md`, and edits show in the next session | Ran the installed version against a test home folder |
| Codex shows the agent skill names without descriptions | Ran the installed version (0.180) |
| Claude Code loads linked skills and doesn't read `.agents/skills` | Ran it in test projects. Not yet tried in the real `~/.claude/skills` |
| Claude Code drops skill descriptions when the list gets long | Ran it on a small model |
| Cursor loads linked skills from `~/.agents/skills` | Ran the app's own loader code on a test folder, not the live app |
| Trae reads `~/.agents/skills` | Read in the app's code; not run |
| DSH reads `~/.agents/skills` and `~/.agents/AGENTS.md` | Documentation for a newer version than the installed one |
| Attaching deletes a joint repo's own skills | Ran it on a scratch repo; two committed skills were deleted |
