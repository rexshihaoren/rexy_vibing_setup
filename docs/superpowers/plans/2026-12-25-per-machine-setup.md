# Per-Machine Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Install the owner's skills and working rules once per Mac, so every project gets them with no per-project setup.

**Architecture:** `scripts/setup.sh` links the skills named in `skills.list`, and one policy file, from this clone into each agent's personal folder. A separate read-only script counts real use from logs the agents already write. The old per-project scripts, bench, incubator and loops are deleted.

**Tech Stack:** bash 3.2, Python standard library (`unittest` for the usage script), git.

**Spec:** `docs/superpowers/specs/2026-12-25-per-machine-setup-design.md`

## Global Constraints

- It must work for the owner before it is made for anyone else: no options, packaging or docs for other users.
- bash 3.2 as shipped with macOS; Python standard library; no new dependencies.
- `policy/personal.md` under 300 tokens and `AGENTS.md` under 400, estimated as characters / 4.
- The script removes only links it owns and the one import file. It never deletes a folder and never touches `~/.claude/skills/synced` or a project file.
- Tests use a temporary repo copy and a temporary home, never the real ones, and finish in under 30 seconds.
- `usage.py` saves nothing and never prints message text.
- **Owner gates.** Steps marked **[OWNER]** need the owner's yes at that moment. Approval of this plan is not that yes.
- This repo is public. Don't name the owner's private projects in new files, commits or pull requests; the details are kept outside this repo.
- End commit messages with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>` and pull request bodies with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.

## Review Focus

Likely surprises the spec doesn't spell out. Each has a test in the task named.

1. `skills.list` has a typo or names a missing skill: stop before changing anything and name the problem (Task 2).
2. An agent's skills folder is itself a link into this clone: report a conflict, never write links into the repo (Task 2).
3. `~/.claude/CLAUDE.md` is a link, possibly broken: treat it as the owner's, never write through it (Task 3).
4. The clone's path contains a space, which would break the import line: refuse before changing anything (Task 3).
5. A log is cut off mid-line because a session is still running: skip that line and count the rest (Task 8).

## Files

| File | Job |
|---|---|
| `skills.list` | Which skills are linked, and where |
| `policy/personal.md` | Working style for every project |
| `scripts/setup.sh` | `install`, `status`, `uninstall` |
| `scripts/test.sh` | All setup tests; also runs `test_usage.py` once it exists |
| `scripts/usage.py`, `scripts/test_usage.py` | Usage count and its tests |
| `AGENTS.md`, `CLAUDE.md`, `README.md`, `CONTEXT.md`, `docs/ai/skills/README.md`, ADR 0001 | This repo's own docs |

Task 1 stands alone. Tasks 2, 3, 8, 4 and 5, in that order, build and merge the setup and the usage count; 6 puts it live; 7 cleans up projects. Work can stop after Task 1, 6 or 7.

---

### Task 1: Speed up the shell

This edits the owner's personal shell files, so the exact change is kept outside this repo. It loads slow parts only in interactive shells.

- [x] **Step 1 [OWNER]: Show the change and get a yes.** The owner asked for additions only.
- [x] **Step 2: Back up, apply and verify.** Startup is faster, prints nothing, and interactive shells are unchanged.

---

### Task 2: Link the skills

**Files:**
- Create: `skills.list`, `scripts/setup.sh`
- Rewrite: `scripts/test.sh`
- Modify: `docs/ai/skills/*/SKILL.md` (all seven)

**Interfaces:**
- Produces: `setup.sh install|status|uninstall`, using only `$HOME` to find agent folders.
- Exit codes: `0` everything in place; `1` something needs the owner (a conflict, or for `status` anything missing or broken); `2` bad usage or a failed precondition, with nothing changed.
- Shell functions Task 3 reuses:
  - `link_state <path> <rel>` prints `absent`, `own`, `moved` or `other`. `<rel>` is `docs/ai/skills/<name>` or `policy/personal.md`.
  - `place_link <path> <rel>` and `remove_link <path> <rel>` act only as the table below allows, and print one line per change or conflict.
- `test.sh` helpers: `new_case` (fresh temp repo copy `$REPO` and home `$FAKE_HOME`, both resolved with `pwd -P`, because macOS temp paths go through a link), `run_setup <args>` (sets `$OUT`, `$CODE`), `snapshot <dir>` (sorted list of paths, link targets and file checksums).

State rules, using the link's literal target text. `$ROOT` is the script's clone, resolved with `pwd -P`.

| State | Meaning | `install` | `uninstall` |
|---|---|---|---|
| `absent` | Nothing there | create | nothing |
| `own` | Target is exactly `$ROOT/<rel>`, even if missing | keep; remove if no longer listed | remove |
| `moved` | Absolute target ending in `/<rel>`, and the folder before it doesn't exist | listed: replace and print the old path; not listed: leave and report | leave and report |
| `other` | Anything else, including another clone that still exists | conflict | leave |

- [ ] **Step 0: Remove private details** from the design and this plan, history included, before the first push.
- [ ] **Step 1: Write `skills.list`**

```
# <skill> <where>   shared = Codex, Cursor, Trae, DSH   both = shared + Claude Code
caveman   both
grill-me  both
tdd       shared
diagnose  shared
```

- [ ] **Step 2: Replace `scripts/test.sh`** with the helpers above and these cases. Run the script as `env -i HOME="$FAKE_HOME" PATH="$PATH" bash "$REPO/scripts/setup.sh" …`, and abort the suite if `$FAKE_HOME` isn't inside the temp folder. The repo copy is the working files (`git ls-files -co --exclude-standard`) plus `git init`, branch `main` and one commit.

| Case | Assertions |
|---|---|
| `fresh_install` | exit 0; four links in `.agents/skills`; exactly `caveman` and `grill-me` in `.claude/skills`; each resolves to a readable `SKILL.md` |
| `second_install_changes_nothing` | `snapshot` equal before and after; exit 0 |
| `conflicts_left_alone` | with a real folder at `tdd`, a file at `caveman` and a link elsewhere at `grill-me`: all three unchanged, `diagnose` linked, exit 1, each conflict path in `$OUT` |
| `dropped_skill_removed` | delete the `tdd` line, install: link gone, `$OUT` names it, other links intact |
| `own_broken_link_removed` | link to `$REPO/docs/ai/skills/gone`: `status` exits 1 and names it; `install` removes it |
| `moved_clone` | install, `mv` the repo, install from the new place: links point to it, old path printed. Repeat with `uninstall` instead: links remain and are reported |
| `second_clone_is_conflict` | install from A, then B: A's links unchanged, exit 1; `uninstall` from B changes nothing |
| `uninstall_restores` | home seeded with unrelated skills, `synced/` and a dotfile: after install and uninstall, `snapshot` equals the original apart from empty folders |
| `worktree_refused` | run from a `git worktree add` checkout: exit 2, home unchanged |
| `bad_list_changes_nothing` | for each of an unknown skill, `where` = `claud`, `../x`, a repeated skill, and an empty list: exit 2, `$OUT` names the problem, home unchanged |
| `list_without_final_newline` | the last skill is still linked |
| `skills_folder_links_into_clone` | `.claude/skills` is a link to `$REPO/docs/ai/skills`: exit 1, repo copy unchanged |
| `status_warns` | on another branch, and with an edited `SKILL.md`: a warning for each, and the exit code stays 0 |
| `skill_headers` | no `SKILL.md` has an `invocation:` key; each `name:` equals its folder |

- [ ] **Step 3: Run it.** `bash scripts/test.sh`. Expected: FAIL, `scripts/setup.sh` missing.
- [ ] **Step 4: Implement `scripts/setup.sh`.** Validate everything (command, worktree, list) before the first write. A worktree is a checkout whose `.git` is a file. All three commands look through both skills folders for `own` and `moved` links rather than trusting the list alone. Create a link only after confirming nothing is at that path.
- [ ] **Step 5: Edit the skill headers.** Remove the `invocation:` line from all seven. Set caveman's description to: `Ultra-compressed replies. Use only when the user asks for caveman mode ("caveman mode", "talk like caveman", /caveman).` Quote it as YAML needs.
- [ ] **Step 6: Run `time bash scripts/test.sh`.** Expected: `OK`, exit 0, under 30 seconds.
- [ ] **Step 7: Commit** `feat: link skills once per machine`.

---

### Task 3: Install the working rules

**Files:**
- Create: `policy/personal.md` (exact text in the design, section 2)
- Modify: `scripts/setup.sh`, `scripts/test.sh`

**Interfaces:**
- Consumes: `link_state`, `place_link`, `remove_link`, exit codes and test helpers from Task 2.
- Produces: links `~/.codex/AGENTS.override.md` and `~/.agents/AGENTS.md`; the file `~/.claude/CLAUDE.md` holding exactly `@$ROOT/policy/personal.md` and a newline.

- [ ] **Step 1: Add these cases to `test.sh`**

| Case | Assertions |
|---|---|
| `policy_fresh` | both links resolve to the policy; `CLAUDE.md` is exactly the import line; `$OUT` says to paste the policy into Cursor and Trae |
| `policy_conflicts` | an existing file at each link path: unchanged, reported, exit 1, skills still linked |
| `claude_md_exists` | file with other text: unchanged, `$OUT` contains the import line to add, exit 1. After adding that line, `install` exits 0 |
| `claude_md_edited_after_install` | extra line added: `uninstall` leaves the file as it is and reports it |
| `claude_md_only_import` | `uninstall` removes it |
| `claude_md_is_link` | to a real file, and to nowhere: link and target unchanged, no file created, exit 1 |
| `claude_md_moved_clone` | `status` reports the old import as broken. Only the old import in the file: `install` rewrites it. Old import plus other text: unchanged, replacement line printed, exit 1 |
| `claude_md_other_clone` | import of a second clone that exists: unchanged, exit 1 |
| `path_with_space` | repo copied to `my repo`: exit 2, home unchanged |
| `codex_agents_md_warning` | `.codex/AGENTS.md` with only an `@…/RTK.md` line: no warning. With another line: `status` warns |
| `policy_size` | `policy/personal.md` under 1,200 characters (`wc -m`) |

Extend `fresh_install`, `second_install_changes_nothing` and `uninstall_restores` to cover the three policy paths, and `status_warns` with an uncommitted policy edit.

- [ ] **Step 2: Run the tests.** Expected: FAIL at `policy_fresh`.
- [ ] **Step 3: Implement.** Compare `CLAUDE.md` as whole lines, never by substring. A blank line at the end still counts as "only the import".
- [ ] **Step 4: Run the tests.** Expected: `OK`, under 30 seconds.
- [ ] **Step 5: Commit** `feat: install personal policy for every agent`.

---

### Task 4: Remove the old system

**Files:**
- Delete: `scripts/attach.sh`, `scripts/inspect_attach_target.sh`, `scripts/loop_issue_worktree.sh`, the four `scripts/generate_*adapter.sh`, `scripts/lib/`, `bench/`, `docs/ai/incubator/`, `docs/ai/loops/`, `docs/ai/skills/grill-me/RUNS.md`, `.cursor/rules/`, `.trae/rules/`
- Create: `CLAUDE.md` containing `@AGENTS.md`
- Rewrite: `AGENTS.md`, `README.md`, `CONTEXT.md`, `docs/ai/skills/README.md`, `.gitignore`
- Modify: `docs/adr/0001-two-mode-project-integration.md`, `scripts/test.sh`

- [ ] **Step 1: Add test cases**
  - `repo_docs`: `AGENTS.md` under 1,600 characters; `CLAUDE.md` is exactly `@AGENTS.md`.
  - `no_stale_references`: `git grep -nE 'attach\.sh|generate_[a-z_]*adapter|agent-skill-usage|agent-source|docs/ai/(incubator|loops)|bench/|inspect_attach'` finds nothing outside `docs/superpowers/`, `docs/adr/` and `scripts/test.sh`.
- [ ] **Step 2: Run the tests.** Expected: FAIL at `repo_docs`.
- [ ] **Step 3: Write `AGENTS.md`**

```markdown
# rexy_vibing_setup

The owner's skills and working rules, linked once per Mac into Codex, Claude Code, Cursor, Trae and DSH. It must work for the owner before it is made for anyone else.

## Layout
- `docs/ai/skills/<name>/SKILL.md`: the skills. Edit them here only.
- `skills.list`: which skills are linked, and where.
- `policy/personal.md`: working style for every project. Under 300 tokens.
- `scripts/setup.sh install|status|uninstall`: manages the links.
- `docs/superpowers/`: designs and plans. Older ones are history.

## Rules
- Edits to a linked skill or the policy are live in every new session. Try changes in a git worktree; keep this clone on `main`.
- `setup.sh` may remove only links it owns and its own import file, never folders or anything else.
- Test with `bash scripts/test.sh`. Never point tests at the real home folder.
- Keep to bash 3.2 and Python's standard library.
- A skill needs only `name` and `description` in its header.
- This repo is public. Never commit secrets, tokens, or private details about the owner or their projects.
- Check a change before calling it done, and say what wasn't checked.
```

- [ ] **Step 4: Rewrite the other docs**
  - `README.md`: what it is, the three commands, how to add or drop a skill, pasting the policy into Cursor and Trae, how to undo it, and the Matt Pocock credit. No instructions for other users.
  - `CONTEXT.md`: define *clone*, *linked skill*, *shared folder*, *personal policy* and *project policy* (which wins on conflict). Drop the attach-mode terms.
  - `docs/ai/skills/README.md`: what a skill folder holds, and the seven skills with the four linked ones marked.
  - ADR 0001: under the title, add `**Superseded on 2026-12-25** by docs/superpowers/specs/2026-12-25-per-machine-setup-design.md.`
  - `.gitignore`: `.DS_Store`, `.agents/`, `.cursor/`, `.trae/`.
- [ ] **Step 5: Delete the files listed**, using `git rm` for tracked ones. First run `git status --short --ignored` on those paths; if it shows anything beyond `.DS_Store`, stop and ask. Also delete the untracked `.agent-skill-usage.json`, whose ignore rule goes in Step 4; its two entries are recorded in the design.
- [ ] **Step 6: Run the tests.** Expected: `OK`, under 30 seconds.
- [ ] **Step 7: Commit** `refactor!: remove attach, bench, incubator and loops`.

---

### Task 5: Review and merge

- [ ] **Step 1: Review the whole branch** against the design with a fresh reviewer. Ask it to try to make `setup.sh` delete or overwrite something it doesn't own, in a temporary home. Fix what it finds and rerun the tests.
- [ ] **Step 2: Repeat the private-name check** from Task 2, Step 0. If it finds one, stop.
- [ ] **Step 3 [OWNER]: Push** `feat/loop-poc-clear-issues` and open a pull request to `main`. The body lists what's removed, and says nothing changes on the Mac until `install` runs.
- [ ] **Step 4 [OWNER]: Merge**, once the owner has reviewed it.
- [ ] **Step 5: Switch the clone:** `git switch main && git pull --ff-only`. Expected: `git status` clean, tests `OK`.

---

### Task 6: Go live

- [ ] **Step 1: Save the before state.** List `~/.agents`, `~/.claude/skills`, `~/.codex/AGENTS*` and `~/.claude/CLAUDE.md` into the scratch folder. If a file already exists at one of the three policy paths, stop and show the owner.
- [ ] **Step 2 [OWNER]: Run `bash scripts/setup.sh install`.** Expected: exit 0, six skill links, two policy links, one import file. Then `status` exits 0.
- [ ] **Step 3: Tidy this repo's leftovers.** Check that `.agents/skills` and `.trae/skills` hold only old copies or links, then delete them, `.agent-source` and the lines attach added to `.git/info/exclude`.
- [ ] **Step 4: Check each agent in a folder unrelated to this repo.** The owner asked for automatic tests, DSH and Claude Code first. Park any other agent that can't be tested automatically; don't hand it to the owner. Use the Codex version the owner runs. For Cursor, Trae and DSH use `diagnose`, because another copy of `grill-me` can come from claude.ai and hide a broken link. A pass means the agent opened `~/.agents/skills/diagnose/SKILL.md` or the same file in this clone.

| Agent | Who | Pass |
|---|---|---|
| Codex | agent | `codex debug prompt-input` shows the four skill names and the policy; a real session asked for `diagnose` opens its `SKILL.md` |
| Claude Code (desktop) | agent | `/caveman` and `/grill-me` run from `~/.claude/skills`, not the synced copy; a plain question gets a terse reply |
| DSH | agent | uses `diagnose`; can say what its working rules are |
| Cursor | agent; park if it can't be automated | agent uses `diagnose` |
| Trae | agent; park if it can't be automated | agent uses `diagnose` |

- [ ] **Step 5: Check that edits are live.** Install a temporary repo copy into a scratch home. Then, with no command in between, add a marker word to the policy and to the body of a `SKILL.md`. `codex debug prompt-input` there shows the policy marker, and reading the skill through its link shows the other. Don't look for a skill's description: Codex 0.180 shows only names.
- [ ] **Step 6: Report every result, including any not run.** Fix a failure in DSH or Claude Code before Task 7. If Trae fails, give the owner the choices: copy skills for Trae only, or leave Trae with the policy alone.
- [ ] **Step 7 [OWNER]: Use it for real.** Start Task 7 only once the owner says it works in their own daily work. The old project copies are the fallback until then.

---

### Task 7: Clean up the four projects

The project details are kept outside this repo. One at a time, each with the owner's yes:

- [ ] **Step 1: List what would go.** A file qualifies only if its content hash matches a version in this repo's history (`git rev-list --all --objects`), or it's a README the old generator wrote. Report anything else and leave it.
- [ ] **Step 2 [OWNER]: Show the list**, including affected branches and worktrees, and get a yes.
- [ ] **Step 3: Tracked files.** Remove them in a temporary worktree on a new branch from `origin/main`, along with any docs and scripts that point to them. Check that the diff holds only listed files.
- [ ] **Step 4 [OWNER]: Push the branch and open a pull request.**
- [ ] **Step 5: Untracked files.** Delete the listed ones, `.agent-source`, and the ignore lines attach added.
- [ ] **Step 6: Confirm** the project's unfinished work is unchanged.

---

### Task 8: Usage count

The owner asked for this straight away: build it on the same branch, after Task 3 and before Task 4.

**Files:** Create `scripts/usage.py`, `scripts/test_usage.py`. Modify `scripts/test.sh`, and `README.md` and `AGENTS.md` (one line each).

**Interfaces:**
- `collect_codex(home: Path, repo: Path) -> AgentUsage`
- `collect_claude(home: Path, repo: Path) -> AgentUsage`
- `AgentUsage`: dataclass with `last_used: dict[tuple[str, str], datetime]` keyed by `(skill, session_id)`, `earliest: datetime | None`, `skipped_files: int`
- `report(usages: dict[str, AgentUsage], repo_skills: list[str], now: datetime) -> str`
- `main() -> int`

What counts, as found in the real logs:

| Agent | Files | A use | Session |
|---|---|---|---|
| Codex | `~/.codex/sessions/**`, `~/.codex/archived_sessions/*`; `.jsonl` and `.jsonl.zst` | A `response_item` whose payload type is `function_call` (`arguments`) or `custom_tool_call` (`input`) and mentions `skills/<name>/SKILL.md` | `session_meta` payload `parent_thread_id`, else `id` |
| Claude Code | `~/.claude/projects/**/*.jsonl` | A `Skill` tool call's `input.skill`, an `attributionSkill` field, or a typed `<command-name>/name` that matches a skill in this repo | `sessionId` |

Skill names keep any plugin prefix, so `superpowers:x` stays separate from `x`. Skip records without a `timestamp`; the real logs hold duplicates without one. Ignore a session if its `cwd` is this repo, inside it, or a worktree folder with the same name.

- [ ] **Step 1: Write `test_usage.py`** with small made-up logs in a temporary home:
  - `test_repeated_lines_count_once`: tool call, attribution and command for one use in one session gives 1
  - `test_same_skill_in_two_sessions_counts_twice`
  - `test_windows`: uses 10, 60 and 100 days old give 1 for 30 days and 2 for 90
  - `test_codex_both_call_shapes` and `test_codex_mention_in_message_is_not_a_use`
  - `test_codex_subagent_counts_with_parent` and `test_archived_duplicate_counts_once`
  - `test_sessions_in_this_repo_ignored`, including a worktree path
  - `test_truncated_last_line_skipped`: earlier uses still count
  - `test_zst_unavailable_reports_skipped`: with the zstd import made to fail, the output says how many files were skipped
  - `test_report`: a repo skill with no use shows 0; Cursor, Trae and DSH show `not measured`; each agent's earliest log date appears; a secret-looking string planted in a message doesn't
  - `test_no_logs`: missing folders give a clear line, not an error
- [ ] **Step 2: Run** `python3 scripts/test_usage.py`. Expected: FAIL, no module `usage`.
- [ ] **Step 3: Implement `scripts/usage.py`.** Read files one line at a time, and skip lines without a relevant marker before parsing JSON.
- [ ] **Step 4: Run the tests**, then add `python3 scripts/test_usage.py` to `test.sh`. Expected: `OK`, still under 30 seconds in all.
- [ ] **Step 5: Run it on the real logs.** Expected: under 10 seconds, with 90-day Codex counts close to the earlier manual count. Explain any gap before trusting it; subagent sessions now count with their parent.
- [ ] **Step 6: Commit** `feat: count skill use from existing logs`.

---

## Finished when

The design's "Done when" list holds, checked line by line, with anything unproven named.
