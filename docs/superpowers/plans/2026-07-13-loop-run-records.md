# Loop Run Records Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add durable per-run markdown records and executor markers to the GitHub issue loop POC so unattended runs can explain what happened without chat handoff.

**Architecture:** Add one shell helper that owns run id generation, executor detection, record creation, and append-only updates. Add one minimal loop runner that uses the helper to create a run boundary, record issue actions, and capture the issue `#7` summary comment link, while keeping the existing issue worktree helper unchanged.

**Tech Stack:** Bash, git, Markdown docs, `gh`, existing shell-based repo verification in `scripts/test.sh`.

---

## File Map

- Create: `scripts/loop_run_record.sh`
  - owns run file naming, executor detection, start/append/finish behavior
- Create: `scripts/loop_issue_run.sh`
  - provides a minimal executable loop entrypoint for the POC and calls `loop_run_record.sh`
- Create: `docs/ai/incubator/runs/README.md`
  - documents the run ledger directory contract and record format
- Modify: `docs/ai/incubator/loops/github-issue-hourly/README.md`
  - describes run records and executor markers as active POC behavior
- Modify: `scripts/test.sh`
  - adds focused tests for the run helper and the minimal loop runner flow

### Task 1: Add failing verification for run records

**Files:**
- Modify: `scripts/test.sh`

- [ ] **Step 1: Add artifact assertions for the new run-record slice**

```bash
assert_file "${ROOT_DIR}/scripts/loop_run_record.sh"
assert_file "${ROOT_DIR}/scripts/loop_issue_run.sh"
assert_file "${ROOT_DIR}/docs/ai/incubator/runs/README.md"
assert_contains "Each loop run writes one markdown record under \`docs/ai/incubator/runs/\`." "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/README.md"
assert_contains "executor=\`trae-cloud\`" "${ROOT_DIR}/docs/ai/incubator/runs/README.md"
assert_contains "executor=\`interactive\`" "${ROOT_DIR}/docs/ai/incubator/runs/README.md"
```

- [ ] **Step 2: Add helper-level tests for deterministic record creation**

```bash
run_repo="${tmp}/run-repo"
mkdir -p "${run_repo}"
git -C "${run_repo}" init -b main >/dev/null 2>&1
git -C "${run_repo}" config user.name "Test User"
git -C "${run_repo}" config user.email "test@example.com"
printf "seed\n" > "${run_repo}/README.md"
git -C "${run_repo}" add README.md
git -C "${run_repo}" commit -m "seed" >/dev/null 2>&1

run_output="$(LOOP_RUN_TIMESTAMP=2026-07-13T12:00:00Z \
  LOOP_RUN_ID=test-run \
  bash "${ROOT_DIR}/scripts/loop_run_record.sh" start \
    --repo "${run_repo}" \
    --issues "1,5")"
run_path="$(printf "%s\n" "${run_output}" | awk -F= '/^path=/{print $2}')"
assert_file "${run_path}"
assert_contains "run_id=test-run" "${run_path}"
assert_contains "status=running" "${run_path}"
assert_contains "executor=interactive" "${run_path}"
assert_contains "issues=1,5" "${run_path}"
```

- [ ] **Step 3: Add append and finish tests**

```bash
LOOP_RUN_TIMESTAMP=2026-07-13T12:00:00Z \
  bash "${ROOT_DIR}/scripts/loop_run_record.sh" append \
  --file "${run_path}" \
  --kind action \
  --message "classified issue #1 as needs-clarification"
LOOP_RUN_TIMESTAMP=2026-07-13T12:00:00Z \
  bash "${ROOT_DIR}/scripts/loop_run_record.sh" finish \
  --file "${run_path}" \
  --status completed
assert_contains "classified issue #1 as needs-clarification" "${run_path}"
assert_contains "status=completed" "${run_path}"
assert_contains "finished_at=2026-07-13T12:00:00Z" "${run_path}"
```

- [ ] **Step 4: Add executor override and loop runner integration tests**

```bash
cloud_output="$(LOOP_RUN_TIMESTAMP=2026-07-13T13:00:00Z \
  LOOP_RUN_ID=cloud-run \
  LOOP_EXECUTOR_OVERRIDE=trae-cloud \
  bash "${ROOT_DIR}/scripts/loop_run_record.sh" start \
    --repo "${run_repo}" \
    --issues "7")"
cloud_path="$(printf "%s\n" "${cloud_output}" | awk -F= '/^path=/{print $2}')"
assert_contains "executor=trae-cloud" "${cloud_path}"

loop_output="$(LOOP_RUN_TIMESTAMP=2026-07-13T14:00:00Z \
  LOOP_RUN_ID=loop-run \
  LOOP_EXECUTOR_OVERRIDE=interactive \
  bash "${ROOT_DIR}/scripts/loop_issue_run.sh" \
    --repo "${run_repo}" \
    --issues "1,5" \
    --summary-comment-url "https://github.example/issues/7#issuecomment-1")"
loop_path="$(printf "%s\n" "${loop_output}" | awk -F= '/^run_record=/{print $2}')"
assert_file "${loop_path}"
assert_contains "summary_comment_url=https://github.example/issues/7#issuecomment-1" "${loop_path}"
assert_contains "snapshot_issue_count=2" "${loop_path}"
assert_contains "status=completed" "${loop_path}"
```

- [ ] **Step 5: Run the test script to confirm it fails before implementation**

Run: `bash scripts/test.sh`
Expected: FAIL because the new scripts and docs do not exist yet

### Task 2: Implement the run record helper and directory contract

**Files:**
- Create: `scripts/loop_run_record.sh`
- Create: `docs/ai/incubator/runs/README.md`

- [ ] **Step 1: Create the run record helper**

```bash
#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage:
  scripts/loop_run_record.sh start --repo <repo> --issues <csv>
  scripts/loop_run_record.sh append --file <path> --kind <kind> --message <text>
  scripts/loop_run_record.sh finish --file <path> --status <completed|failed>
EOF
}

timestamp_now() {
  if [[ -n "${LOOP_RUN_TIMESTAMP:-}" ]]; then
    printf "%s\n" "${LOOP_RUN_TIMESTAMP}"
  else
    date -u +"%Y-%m-%dT%H:%M:%SZ"
  fi
}

detect_executor() {
  if [[ -n "${LOOP_EXECUTOR_OVERRIDE:-}" ]]; then
    printf "%s\n" "${LOOP_EXECUTOR_OVERRIDE}"
    return
  fi
  if [[ "${TRAE_CLOUD_EXECUTION:-}" == "1" || "${TRAE_EXECUTOR:-}" == "trae-cloud" ]]; then
    printf "%s\n" "trae-cloud"
    return
  fi
  if [[ -t 0 || -t 1 ]]; then
    printf "%s\n" "interactive"
    return
  fi
  printf "%s\n" "interactive"
}

record_path_for() {
  local repo_root="$1"
  local run_id="$2"
  printf "%s/docs/ai/incubator/runs/%s-%s.md\n" "${repo_root}" "$(timestamp_now)" "${run_id}"
}

append_line() {
  local file="$1"
  local line="$2"
  printf "%s\n" "${line}" >> "${file}"
}

command="${1:-}"
[[ -n "${command}" ]] || { usage; fail "missing command"; }
shift || true

case "${command}" in
  start)
    repo=""
    issues=""
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --repo) repo="$2"; shift 2 ;;
        --issues) issues="$2"; shift 2 ;;
        *) fail "unknown argument: $1" ;;
      esac
    done
    [[ -n "${repo}" ]] || fail "missing --repo"
    [[ -n "${issues}" ]] || fail "missing --issues"
    repo="$(cd "${repo}" && pwd)"
    git -C "${repo}" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "repo is not a git work tree: ${repo}"
    run_id="${LOOP_RUN_ID:-$(date -u +"%Y%m%dT%H%M%SZ")}"
    file="$(record_path_for "${repo}" "${run_id}")"
    mkdir -p "$(dirname "${file}")"
    started_at="$(timestamp_now)"
    executor="$(detect_executor)"
    branch="$(git -C "${repo}" branch --show-current)"
    head_commit="$(git -C "${repo}" rev-parse HEAD)"
    issue_count="$(printf "%s" "${issues}" | awk -F',' '{print NF}')"
    cat > "${file}" <<EOF
# Loop Run ${run_id}

run_id=${run_id}
started_at=${started_at}
status=running
executor=${executor}
repo_root=${repo}
branch=${branch}
head_commit=${head_commit}
issues=${issues}
snapshot_issue_count=${issue_count}

## Actions
EOF
    printf "path=%s\n" "${file}"
    ;;
  append)
    file=""
    kind=""
    message=""
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --file) file="$2"; shift 2 ;;
        --kind) kind="$2"; shift 2 ;;
        --message) message="$2"; shift 2 ;;
        *) fail "unknown argument: $1" ;;
      esac
    done
    [[ -f "${file}" ]] || fail "missing --file"
    [[ -n "${kind}" ]] || fail "missing --kind"
    [[ -n "${message}" ]] || fail "missing --message"
    append_line "${file}" "- $(timestamp_now) ${kind}: ${message}"
    ;;
  finish)
    file=""
    status=""
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --file) file="$2"; shift 2 ;;
        --status) status="$2"; shift 2 ;;
        *) fail "unknown argument: $1" ;;
      esac
    done
    [[ -f "${file}" ]] || fail "missing --file"
    [[ "${status}" == "completed" || "${status}" == "failed" ]] || fail "status must be completed or failed"
    append_line "${file}" ""
    append_line "${file}" "finished_at=$(timestamp_now)"
    append_line "${file}" "status=${status}"
    ;;
  *)
    usage
    fail "unknown command: ${command}"
    ;;
esac
```

- [ ] **Step 2: Create the run ledger README**

```md
# Loop Run Records

Each loop run writes one markdown record under `docs/ai/incubator/runs/`.

Filename format:

- `YYYY-MM-DDTHHMMSSZ-<run_id>.md`

Required header fields:

- `run_id=...`
- `started_at=...`
- `status=running|completed|failed`
- `executor=trae-cloud|interactive|unknown`
- `repo_root=...`
- `branch=...`
- `head_commit=...`
- `issues=...`
- `snapshot_issue_count=...`

The first implementation writes markdown for inspectability first. Future automation may parse these records, but the POC source of truth is the markdown file itself.
```

- [ ] **Step 3: Make the helper executable**

Run: `chmod +x scripts/loop_run_record.sh`
Expected: command succeeds

### Task 3: Add the minimal loop runner and document the active behavior

**Files:**
- Create: `scripts/loop_issue_run.sh`
- Modify: `docs/ai/incubator/loops/github-issue-hourly/README.md`

- [ ] **Step 1: Create the minimal loop runner**

```bash
#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="${ROOT_DIR}"
ISSUES=""
SUMMARY_COMMENT_URL=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      REPO_DIR="$2"
      shift 2
      ;;
    --issues)
      ISSUES="$2"
      shift 2
      ;;
    --summary-comment-url)
      SUMMARY_COMMENT_URL="$2"
      shift 2
      ;;
    *)
      fail "unknown argument: $1"
      ;;
  esac
done

[[ -n "${ISSUES}" ]] || fail "missing --issues"
REPO_DIR="$(cd "${REPO_DIR}" && pwd)"

run_output="$(bash "${ROOT_DIR}/scripts/loop_run_record.sh" start --repo "${REPO_DIR}" --issues "${ISSUES}")"
RUN_RECORD="$(printf "%s\n" "${run_output}" | awk -F= '/^path=/{print $2}')"
[[ -n "${RUN_RECORD}" ]] || fail "run record path not returned"

IFS=',' read -r -a issue_array <<< "${ISSUES}"
for issue in "${issue_array[@]}"; do
  issue_trimmed="$(printf "%s" "${issue}" | xargs)"
  bash "${ROOT_DIR}/scripts/loop_run_record.sh" append \
    --file "${RUN_RECORD}" \
    --kind action \
    --message "queued issue #${issue_trimmed}"
done

if [[ -n "${SUMMARY_COMMENT_URL}" ]]; then
  bash "${ROOT_DIR}/scripts/loop_run_record.sh" append \
    --file "${RUN_RECORD}" \
    --kind link \
    --message "summary_comment_url=${SUMMARY_COMMENT_URL}"
fi

bash "${ROOT_DIR}/scripts/loop_run_record.sh" finish \
  --file "${RUN_RECORD}" \
  --status completed

printf "run_record=%s\n" "${RUN_RECORD}"
```

- [ ] **Step 2: Update the loop README to make run records part of the POC contract**

```md
## Active Constraints

- each actionable issue gets a separate branch and worktree from `main`
- clarification-only issues stay in comment-only mode until they become eligible
- run evidence lives under `docs/ai/incubator/runs/`
- executor markers distinguish unattended cloud runs from local execution

## Run Records

Each loop run writes one markdown record under `docs/ai/incubator/runs/`.

Current executor markers:

- executor=`trae-cloud`
- executor=`interactive`
- executor=`unknown`

Each run should capture the issue snapshot boundary, issue actions, and the issue `#7` summary comment URL when that comment is posted.
```

- [ ] **Step 3: Make the loop runner executable**

Run: `chmod +x scripts/loop_issue_run.sh`
Expected: command succeeds

### Task 4: Verify the run-record flow end to end

**Files:**
- Modify: `scripts/test.sh`
- Verify: `docs/ai/incubator/runs/README.md`
- Verify: `docs/ai/incubator/loops/github-issue-hourly/README.md`

- [ ] **Step 1: Run the repo verification script**

Run: `bash scripts/test.sh`
Expected: `OK`

- [ ] **Step 2: Inspect the generated test run record expectations**

Run: `bash scripts/test.sh | tail -n 1`
Expected: `OK`

- [ ] **Step 3: Review the diff for the `#8` slice only**

Run: `git diff -- scripts/test.sh scripts/loop_run_record.sh scripts/loop_issue_run.sh docs/ai/incubator/runs/README.md docs/ai/incubator/loops/github-issue-hourly/README.md`
Expected: diff only shows the new run-record behavior and docs

- [ ] **Step 4: Commit the implementation**

```bash
git add scripts/test.sh scripts/loop_run_record.sh scripts/loop_issue_run.sh docs/ai/incubator/runs/README.md docs/ai/incubator/loops/github-issue-hourly/README.md
git commit -m "feat: add loop run records"
```
