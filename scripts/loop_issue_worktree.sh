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
      [[ $# -ge 2 ]] || fail "missing value for --repo"
      REPO_DIR="$2"
      shift 2
      ;;
    --issue)
      [[ $# -ge 2 ]] || fail "missing value for --issue"
      ISSUE_NUMBER="$2"
      shift 2
      ;;
    --path)
      [[ $# -ge 2 ]] || fail "missing value for --path"
      WORKTREE_PATH="$2"
      shift 2
      ;;
    --branch)
      [[ $# -ge 2 ]] || fail "missing value for --branch"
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
if git -C "${REPO_DIR}" show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
  fail "branch already exists: ${BRANCH_NAME}"
fi

git -C "${REPO_DIR}" worktree add -b "${BRANCH_NAME}" "${WORKTREE_PATH}" main >/dev/null

echo "Created worktree:"
echo "repo=${REPO_DIR}"
echo "branch=${BRANCH_NAME}"
echo "path=${WORKTREE_PATH}"
echo "base=main"
