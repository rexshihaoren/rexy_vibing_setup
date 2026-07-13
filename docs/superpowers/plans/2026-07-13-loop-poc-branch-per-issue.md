# Loop POC Branch-Per-Issue Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Update the loop POC so each actionable issue gets its own branch and worktree from `main`, while the Trae Cloud execution requirement is explicitly parked in issue `#8`.

**Architecture:** Add one focused shell helper that creates an issue-specific worktree from `main`, then update the incubator loop docs to make this branching model part of the POC contract. Keep the parked cloud requirement out of the active POC flow by referencing issue `#8` in the loop docs instead of treating cloud execution as implemented.

**Tech Stack:** Bash, git worktree, Markdown docs, existing shell-based repo tests.

---

### Task 1: Add a failing verification for the branch-per-issue slice

**Files:**
- Modify: `scripts/test.sh`

- [ ] **Step 1: Add assertions for the new loop artifacts**

```bash
assert_file "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/branching-model.md"
assert_contains "Parked requirement: Trae Cloud execution tracking lives in issue \`#8\`." "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/README.md"
assert_file "${ROOT_DIR}/scripts/loop_issue_worktree.sh"
```

- [ ] **Step 2: Add a failing integration test for the helper script**

```bash
loop_repo="${tmp}/loop-repo"
loop_worktree="${tmp}/loop-worktree"
mkdir -p "${loop_repo}"
git -C "${loop_repo}" init -b main >/dev/null 2>&1
git -C "${loop_repo}" config user.name "Test User"
git -C "${loop_repo}" config user.email "test@example.com"
printf "seed\n" > "${loop_repo}/README.md"
git -C "${loop_repo}" add README.md
git -C "${loop_repo}" commit -m "seed" >/dev/null 2>&1
bash "${ROOT_DIR}/scripts/loop_issue_worktree.sh" --repo "${loop_repo}" --issue 5 --path "${loop_worktree}"
[[ -d "${loop_worktree}" ]] || fail "expected worktree path: ${loop_worktree}"
assert_contains "## issue-5" <(git -C "${loop_worktree}" status --short --branch)
```

- [ ] **Step 3: Run test to verify it fails**

Run: `bash scripts/test.sh`
Expected: FAIL because `branching-model.md` and `scripts/loop_issue_worktree.sh` do not exist yet

### Task 2: Implement the helper script and branching docs

**Files:**
- Create: `scripts/loop_issue_worktree.sh`
- Create: `docs/ai/incubator/loops/github-issue-hourly/branching-model.md`
- Modify: `docs/ai/incubator/loops/github-issue-hourly/README.md`
- Modify: `docs/ai/incubator/loops/github-issue-hourly/issue-state-machine.md`

- [ ] **Step 1: Add the helper script**

```bash
#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="${ROOT_DIR}"
ISSUE_NUMBER=""
WORKTREE_PATH=""
BRANCH_NAME=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      REPO_DIR="$2"
      shift 2
      ;;
    --issue)
      ISSUE_NUMBER="$2"
      shift 2
      ;;
    --path)
      WORKTREE_PATH="$2"
      shift 2
      ;;
    --branch)
      BRANCH_NAME="$2"
      shift 2
      ;;
    *)
      fail "unknown argument: $1"
      ;;
  esac
done

[[ -n "${ISSUE_NUMBER}" ]] || fail "missing --issue"
[[ "${ISSUE_NUMBER}" =~ ^[0-9]+$ ]] || fail "issue must be numeric"

REPO_DIR="$(cd "${REPO_DIR}" && pwd)"
git -C "${REPO_DIR}" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "repo is not a git work tree: ${REPO_DIR}"
git -C "${REPO_DIR}" show-ref --verify --quiet refs/heads/main || fail "main branch not found in ${REPO_DIR}"

if [[ -z "${BRANCH_NAME}" ]]; then
  BRANCH_NAME="issue-${ISSUE_NUMBER}"
fi

if [[ -z "${WORKTREE_PATH}" ]]; then
  WORKTREE_PATH="$(cd "${REPO_DIR}/.." && pwd)/$(basename "${REPO_DIR}")-issue-${ISSUE_NUMBER}"
fi

[[ ! -e "${WORKTREE_PATH}" ]] || fail "worktree path already exists: ${WORKTREE_PATH}"
git -C "${REPO_DIR}" show-ref --verify --quiet "refs/heads/${BRANCH_NAME}" && fail "branch already exists: ${BRANCH_NAME}"

git -C "${REPO_DIR}" worktree add -b "${BRANCH_NAME}" "${WORKTREE_PATH}" main >/dev/null

echo "Created worktree:"
echo "repo=${REPO_DIR}"
echo "branch=${BRANCH_NAME}"
echo "path=${WORKTREE_PATH}"
echo "base=main"
```

- [ ] **Step 2: Add the branching-model doc**

```md
# Branching Model

Each actionable issue in this POC gets its own branch and worktree from `main`.

Rules:
- never implement two issues on the same branch
- create the issue branch from `main`
- keep issue-scoped work isolated until reviewed
- treat clarification-only issues as comments first, with no implementation branch until they become eligible

Suggested helper:

```bash
scripts/loop_issue_worktree.sh --issue 5
```
```

- [ ] **Step 3: Update the loop README**

```md
## Active Constraints

- each actionable issue gets a separate branch and worktree from `main`
- clarification-only issues stay in comment-only mode until they become eligible
- parked requirement: Trae Cloud execution tracking lives in issue `#8`
```

- [ ] **Step 4: Update the issue state machine**

```md
When an issue becomes `eligible`:
- create a dedicated branch and worktree from `main`
- keep that branch scoped to exactly one issue
```

- [ ] **Step 5: Make the script executable**

Run: `chmod +x scripts/loop_issue_worktree.sh`
Expected: command succeeds

### Task 3: Verify and record the new loop behavior

**Files:**
- Modify: `scripts/test.sh`
- Modify: GitHub issue `#7` comment thread

- [ ] **Step 1: Run the repo test suite**

Run: `bash scripts/test.sh`
Expected: `OK`

- [ ] **Step 2: Comment on issue `#7` with the branching-model correction**

Run: `gh issue comment 7 --repo rexshihaoren/rexy_vibing_setup --body-file /tmp/issue7-branching-update.md`
Expected: comment posted successfully

- [ ] **Step 3: Commit**

```bash
git add scripts/test.sh scripts/loop_issue_worktree.sh docs/ai/incubator/loops/github-issue-hourly docs/superpowers/plans/2026-07-13-loop-poc-branch-per-issue.md
git commit -m "feat: enforce branch-per-issue loop poc flow"
```
