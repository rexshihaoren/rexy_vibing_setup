#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_file() {
  local path="$1"
  [[ -f "${path}" ]] || fail "missing file: ${path}"
}

assert_not_file() {
  local path="$1"
  [[ ! -f "${path}" ]] || fail "unexpected file: ${path}"
}

assert_dir() {
  local path="$1"
  [[ -d "${path}" ]] || fail "missing dir: ${path}"
}

assert_contains() {
  local needle="$1"
  local path="$2"
  grep -F -- "${needle}" "${path}" >/dev/null 2>&1 || fail "expected '${needle}' in ${path}"
}

assert_not_contains() {
  local needle="$1"
  local path="$2"
  if grep -F -- "${needle}" "${path}" >/dev/null 2>&1; then
    fail "did not expect '${needle}' in ${path}"
  fi
}

assert_branch() {
  local expected="$1"
  local path="$2"
  local actual
  actual="$(git -C "${path}" branch --show-current)"
  [[ "${actual}" == "${expected}" ]] || fail "expected branch '${expected}' in ${path}, got '${actual}'"
}

assert_exit_nonzero() {
  local name="$1"
  shift
  set +e
  "$@" >/dev/null 2>&1
  local code=$?
  set -e
  [[ "${code}" -ne 0 ]] || fail "expected non-zero exit for ${name}"
}

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

assert_file "${ROOT_DIR}/AGENTS.md"
assert_not_file "${ROOT_DIR}/AGENT.md"
assert_not_file "${ROOT_DIR}/CLAUDE.md"
assert_not_file "${ROOT_DIR}/CURSOR.md"
assert_not_file "${ROOT_DIR}/.cursorrules"
assert_file "${ROOT_DIR}/docs/ai/incubator/README.md"
assert_file "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/README.md"
assert_file "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/issue-state-machine.md"
assert_file "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/clarification-comment.md"
assert_file "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/branching-model.md"
assert_file "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/RUNS.md"
assert_dir "${ROOT_DIR}/docs/ai/incubator/skills"
assert_dir "${ROOT_DIR}/docs/ai/incubator/archive"
assert_contains "Promotion Gate" "${ROOT_DIR}/docs/ai/incubator/README.md"
assert_contains "no logged" "${ROOT_DIR}/docs/ai/incubator/README.md"
assert_contains "blocked" "${ROOT_DIR}/docs/ai/incubator/README.md"
assert_file "${ROOT_DIR}/docs/ai/loops/README.md"
assert_contains "Loop Contract" "${ROOT_DIR}/docs/ai/loops/README.md"
for incubator_skill in code-review writing-plans git-workflow browser-testing subagent-delegation; do
  assert_file "${ROOT_DIR}/docs/ai/incubator/skills/${incubator_skill}/SKILL.md"
  assert_file "${ROOT_DIR}/docs/ai/incubator/skills/${incubator_skill}/RUNS.md"
done
assert_file "${ROOT_DIR}/.cursor/rules/agent-loop.mdc"
assert_file "${ROOT_DIR}/.cursor/rules/review-and-verify.mdc"
assert_file "${ROOT_DIR}/.cursor/rules/safety-guardrails.mdc"
assert_file "${ROOT_DIR}/.trae/rules/agent-loop.md"
assert_file "${ROOT_DIR}/.trae/rules/review-and-verify.md"
assert_file "${ROOT_DIR}/.trae/rules/safety-guardrails.md"
assert_contains "Runtime Rule Files" "${ROOT_DIR}/AGENTS.md"
assert_contains "## Loops" "${ROOT_DIR}/AGENTS.md"
assert_contains "## Incubator" "${ROOT_DIR}/AGENTS.md"
assert_contains "docs/ai/loops/" "${ROOT_DIR}/AGENTS.md"
assert_contains "Optional IDE Rule Files" "${ROOT_DIR}/README.md"
assert_contains "Parked requirement: Trae Cloud execution tracking lives in issue \`#8\`." "${ROOT_DIR}/docs/ai/incubator/loops/github-issue-hourly/README.md"
assert_contains "Read \`docs/ai/skills/<skill-name>/SKILL.md\` if it exists." "${ROOT_DIR}/AGENTS.md"
assert_contains "Otherwise read \`.agents/skills/<skill-name>/SKILL.md\` if it exists." "${ROOT_DIR}/AGENTS.md"
assert_contains "Otherwise read \`.cursor/skills/<skill-name>/SKILL.md\` if it exists." "${ROOT_DIR}/AGENTS.md"
assert_contains "Otherwise read \`.trae/skills/<skill-name>/SKILL.md\` if it exists." "${ROOT_DIR}/AGENTS.md"
assert_contains "Policy and runtime resolution contract lives in \`AGENTS.md\`." "${ROOT_DIR}/docs/ai/skills/README.md"

tmp="$(mktemp -d)"
cleanup() { rm -rf "${tmp}"; }
trap cleanup EXIT

target="${tmp}/proj"

mkdir -p "${target}"
inspect_output="$(bash "${ROOT_DIR}/scripts/inspect_attach_target.sh" "${target}")"
assert_contains "Policy file: none" <(printf "%s\n" "${inspect_output}")
assert_contains "Agent integration mode: none" <(printf "%s\n" "${inspect_output}")
assert_contains "Agent-aware signals: none" <(printf "%s\n" "${inspect_output}")

rm -rf "${target}"
bash "${ROOT_DIR}/scripts/generate_adapter.sh" --runtime trae --target "${target}"
assert_dir "${target}/.trae/skills"
assert_file "${target}/.trae/skills/README.md"
assert_file "${target}/.trae/skills/caveman/SKILL.md"
assert_contains "Trae Skills Adapter" "${target}/.trae/skills/README.md"
assert_contains "scripts/generate_trae_adapter.sh --target <repo>" "${target}/.trae/skills/README.md"

rm -rf "${target}"
bash "${ROOT_DIR}/scripts/generate_adapter.sh" --runtime cursor --target "${target}"
assert_dir "${target}/.cursor/skills"
assert_file "${target}/.cursor/skills/README.md"
assert_file "${target}/.cursor/skills/caveman/SKILL.md"
assert_contains "Cursor Skills Adapter" "${target}/.cursor/skills/README.md"
assert_contains "scripts/generate_cursor_adapter.sh --target <repo>" "${target}/.cursor/skills/README.md"

rm -rf "${target}"
bash "${ROOT_DIR}/scripts/generate_adapter.sh" --runtime codex --target "${target}"
assert_dir "${target}/.agents/skills"
assert_file "${target}/.agents/skills/README.md"
assert_file "${target}/.agents/skills/caveman/SKILL.md"
assert_contains "Codex Skills Adapter" "${target}/.agents/skills/README.md"
assert_contains "scripts/generate_codex_adapter.sh --target <repo>" "${target}/.agents/skills/README.md"

rm -rf "${target}"
attach_output="$(bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --mode joint --ide codex)"
assert_contains "Using requested mode: joint" <(printf "%s\n" "${attach_output}")
assert_contains "Generated adapters: codex" <(printf "%s\n" "${attach_output}")
assert_file "${target}/.agent-source"
assert_contains "managed_paths=.agent-source:.agents/skills" "${target}/.agent-source"
assert_dir "${target}/.agents/skills"
assert_file "${target}/.agents/skills/README.md"
assert_file "${target}/.agents/skills/caveman/SKILL.md"
assert_contains "Codex Skills Adapter" "${target}/.agents/skills/README.md"
assert_not_file "${target}/AGENTS.md"

assert_exit_nonzero "generate adapter invalid runtime" bash "${ROOT_DIR}/scripts/generate_adapter.sh" --runtime nope --target "${target}"

rm -rf "${target}"
attach_output="$(printf "joint\n" | bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --ide trae 2>/dev/null)"
assert_contains "Selected mode: joint" <(printf "%s\n" "${attach_output}")
assert_contains "Persisted mode metadata to .agent-source." <(printf "%s\n" "${attach_output}")
assert_contains "Joint mode selected; leaving root AGENTS.md untouched." <(printf "%s\n" "${attach_output}")
assert_contains "Generated adapters: trae" <(printf "%s\n" "${attach_output}")
assert_file "${target}/.agent-source"
assert_contains "mode=joint" "${target}/.agent-source"
assert_contains "policy_source=${ROOT_DIR}/AGENTS.md" "${target}/.agent-source"
assert_contains "skills_source=${ROOT_DIR}/docs/ai/skills" "${target}/.agent-source"
assert_contains "managed_paths=.agent-source:.trae/skills" "${target}/.agent-source"
assert_file "${target}/.trae/skills/caveman/SKILL.md"
assert_not_file "${target}/AGENTS.md"
[[ ! -d "${target}/.cursor/skills" ]] || fail "unexpected cursor adapter for joint trae mode"

attach_output="$(bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --ide cursor)"
assert_contains "Using persisted mode: joint" <(printf "%s\n" "${attach_output}")
assert_file "${target}/.cursor/skills/caveman/SKILL.md"
assert_contains "managed_paths=.agent-source:.trae/skills:.cursor/skills" "${target}/.agent-source"

inspect_output="$(bash "${ROOT_DIR}/scripts/inspect_attach_target.sh" "${target}")"
assert_contains "Policy file: none" <(printf "%s\n" "${inspect_output}")
assert_contains "Agent integration mode: joint" <(printf "%s\n" "${inspect_output}")
assert_contains "Managed paths tracked by this setup:" <(printf "%s\n" "${inspect_output}")
assert_contains "- .agent-source" <(printf "%s\n" "${inspect_output}")
assert_contains "- .agent-source" <(printf "%s\n" "${inspect_output}")
assert_contains "- .cursor/skills/" <(printf "%s\n" "${inspect_output}")
assert_contains "- .trae/skills/" <(printf "%s\n" "${inspect_output}")

rm -rf "${target}"
attach_output="$(bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --mode personal --ide both)"
assert_contains "Using requested mode: personal" <(printf "%s\n" "${attach_output}")
assert_contains "Installed root AGENTS.md for personal mode." <(printf "%s\n" "${attach_output}")
assert_contains "Generated adapters: codex, trae, cursor" <(printf "%s\n" "${attach_output}")
assert_file "${target}/AGENTS.md"
assert_file "${target}/.agent-source"
assert_contains "mode=personal" "${target}/.agent-source"
assert_contains "managed_paths=.agent-source:AGENTS.md:.agents/skills:.trae/skills:.cursor/skills" "${target}/.agent-source"
assert_contains "Read \`docs/ai/skills/<skill-name>/SKILL.md\` if it exists." "${target}/AGENTS.md"
assert_file "${target}/.agents/skills/caveman/SKILL.md"
assert_file "${target}/.trae/skills/caveman/SKILL.md"
assert_file "${target}/.cursor/skills/caveman/SKILL.md"

attach_output="$(bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --ide both)"
assert_contains "Using persisted mode: personal" <(printf "%s\n" "${attach_output}")
assert_contains "Root AGENTS.md already present; kept existing file." <(printf "%s\n" "${attach_output}")

rm -rf "${target}"
mkdir -p "${target}"
printf "project-owned\n" > "${target}/AGENTS.md"
attach_output="$(bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --mode personal --ide trae)"
assert_contains "Root AGENTS.md already present; kept existing file." <(printf "%s\n" "${attach_output}")
assert_contains "project-owned" "${target}/AGENTS.md"
assert_file "${target}/.agent-source"
assert_contains "managed_paths=.agent-source:.trae/skills" "${target}/.agent-source"
assert_file "${target}/.trae/skills/caveman/SKILL.md"
assert_not_file "${target}/.cursor/skills/caveman/SKILL.md"

inspect_output="$(bash "${ROOT_DIR}/scripts/inspect_attach_target.sh" "${target}")"
assert_contains "Policy file: AGENTS.md" <(printf "%s\n" "${inspect_output}")
assert_contains "Agent integration mode: personal" <(printf "%s\n" "${inspect_output}")

rm -rf "${target}"
mkdir -p "${target}"
printf "legacy agent\n" > "${target}/AGENT.md"
printf "legacy claude\n" > "${target}/CLAUDE.md"
attach_output="$(bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --mode joint --ide trae 2>&1)"
assert_contains "Legacy agent files detected:" <(printf "%s\n" "${attach_output}")
assert_contains "- AGENT.md" <(printf "%s\n" "${attach_output}")
assert_contains "- CLAUDE.md" <(printf "%s\n" "${attach_output}")
assert_contains "Non-interactive run; kept legacy agent files." <(printf "%s\n" "${attach_output}")
assert_file "${target}/AGENT.md"
assert_file "${target}/CLAUDE.md"

interactive_output="${tmp}/interactive-attach-output.txt"
rm -rf "${target}"
mkdir -p "${target}"
printf "legacy agent\n" > "${target}/AGENT.md"
printf "legacy claude\n" > "${target}/CLAUDE.md"
python3 - <<'PY' "${ROOT_DIR}" "${target}" > "${interactive_output}"
import os
import pty
import select
import sys

root = sys.argv[1]
target = sys.argv[2]
cmd = ["bash", f"{root}/scripts/attach.sh", target, "--mode", "joint", "--ide", "trae"]

pid, fd = pty.fork()
if pid == 0:
    os.execvp(cmd[0], cmd)

output = bytearray()
sent_confirm = False

while True:
    rlist, _, _ = select.select([fd], [], [], 5.0)
    if not rlist:
        break
    try:
        data = os.read(fd, 4096)
    except OSError:
        break
    if not data:
        break
    output += data
    if not sent_confirm and b"Delete these legacy agent files? [y/N]:" in output:
        os.write(fd, b"y\n")
        sent_confirm = True

_, status = os.waitpid(pid, 0)
exit_code = os.waitstatus_to_exitcode(status)

sys.stdout.write(output.decode(errors="replace"))
sys.stdout.write(f"\nEXIT={exit_code}\n")
sys.stdout.write(f"PROMPT_SEEN={'yes' if sent_confirm else 'no'}\n")
PY
assert_contains "Legacy agent files detected:" "${interactive_output}"
assert_contains "Delete these legacy agent files? [y/N]:" "${interactive_output}"
assert_contains "Deleted legacy agent files." "${interactive_output}"
assert_contains "EXIT=0" "${interactive_output}"
assert_contains "PROMPT_SEEN=yes" "${interactive_output}"
assert_not_file "${target}/AGENT.md"
assert_not_file "${target}/CLAUDE.md"

self_attach_output="${tmp}/self-attach-output.txt"
set +e
bash "${ROOT_DIR}/scripts/attach.sh" "${ROOT_DIR}" --mode joint --ide trae >"${self_attach_output}" 2>&1
self_attach_code=$?
set -e
[[ "${self_attach_code}" -ne 0 ]] || fail "expected self-attach to fail"
assert_contains "Target repo resolves to this setup repo; aborting self-attach." "${self_attach_output}"

assert_exit_nonzero "attach invalid ide" bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --mode personal --ide nope
assert_exit_nonzero "attach invalid mode" bash "${ROOT_DIR}/scripts/attach.sh" "${target}" --mode nope --ide both

loop_repo="${tmp}/loop-repo"
loop_worktree="${tmp}/loop-worktree"
mkdir -p "${loop_repo}"
git -C "${loop_repo}" init -b main >/dev/null 2>&1
git -C "${loop_repo}" config user.name "Test User"
git -C "${loop_repo}" config user.email "test@example.com"
printf "seed\n" > "${loop_repo}/README.md"
git -C "${loop_repo}" add README.md
git -C "${loop_repo}" commit -m "seed" >/dev/null 2>&1
bash "${ROOT_DIR}/scripts/loop_issue_worktree.sh" --repo "${loop_repo}" --issue 5 --path "${loop_worktree}" >/dev/null
assert_dir "${loop_worktree}"
assert_branch "issue-5" "${loop_worktree}"
assert_contains "seed" "${loop_worktree}/README.md"

echo "OK"
