#!/usr/bin/env bash
set -euo pipefail

# Paired-delta skill benchmark runner.
# Model-agnostic: set AGENT_CLI to any agent that reads a prompt from stdin
# or a file and prints its response to stdout.
#
# Usage: bash bench/run.sh <skill> [runs]
#   runs defaults to 1

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BENCH_DIR="${ROOT_DIR}/bench"
SKILL="${1:-}"
RUNS="${2:-1}"

if [[ -z "${SKILL}" ]]; then
  echo "Usage: $0 <skill> [runs]" >&2
  exit 1
fi

TASK_DIR="${BENCH_DIR}/tasks/${SKILL}"
[[ -d "${TASK_DIR}" ]] || { echo "No task for skill: ${SKILL}" >&2; exit 1; }
[[ -f "${TASK_DIR}/task.md" ]] || { echo "Missing task.md for ${SKILL}" >&2; exit 1; }
[[ -f "${TASK_DIR}/verify.sh" ]] || { echo "Missing verify.sh for ${SKILL}" >&2; exit 1; }

SKILL_FILE=""
for candidate in \
  "${ROOT_DIR}/docs/ai/skills/${SKILL}/SKILL.md" \
  "${ROOT_DIR}/docs/ai/incubator/skills/${SKILL}/SKILL.md"; do
  if [[ -f "${candidate}" ]]; then
    SKILL_FILE="${candidate}"
    break
  fi
done
[[ -n "${SKILL_FILE}" ]] || { echo "No SKILL.md found for ${SKILL}" >&2; exit 1; }

# Default agent CLI: try common runtimes. Override with AGENT_CLI.
AGENT_CLI="${AGENT_CLI:-}"
if [[ -z "${AGENT_CLI}" ]]; then
  if command -v codex >/dev/null 2>&1; then
    AGENT_CLI="codex exec --non-interactive --skip-git-repo-check"
  elif command -v claude >/dev/null 2>&1; then
    AGENT_CLI="claude --print"
  else
    echo "No agent CLI found. Set AGENT_CLI to a command that reads a prompt and prints the response." >&2
    exit 1
  fi
fi

TMP="$(mktemp -d)"
cleanup() { rm -rf "${TMP}"; }
trap cleanup EXIT

without_pass=0
with_pass=0

for ((i=1; i<=RUNS; i++)); do
  # --- Without skill ---
  "${AGENT_CLI}" < "${TASK_DIR}/task.md" > "${TMP}/without.txt" 2>/dev/null || true
  if bash "${TASK_DIR}/verify.sh" "${TMP}/without.txt"; then
    without_pass=$((without_pass + 1))
  fi

  # --- With skill ---
  {
    echo "=== SKILL ==="
    cat "${SKILL_FILE}"
    echo ""
    echo "=== TASK ==="
    cat "${TASK_DIR}/task.md"
  } > "${TMP}/with_prompt.txt"
  "${AGENT_CLI}" < "${TMP}/with_prompt.txt" > "${TMP}/with.txt" 2>/dev/null || true
  if bash "${TASK_DIR}/verify.sh" "${TMP}/with.txt"; then
    with_pass=$((with_pass + 1))
  fi
done

without_rate=$(awk "BEGIN {printf \"%.2f\", ${without_pass}/${RUNS}}")
with_rate=$(awk "BEGIN {printf \"%.2f\", ${with_pass}/${RUNS}}")
score=$(awk "BEGIN {printf \"%.2f\", ${with_rate} - ${without_rate}}")

if awk "BEGIN {exit !(${score} > 0.1)}"; then
  class="golden"
elif awk "BEGIN {exit !(${score} < -0.1)}"; then
  class="harmful"
else
  class="ineffective"
fi

# Update scores.json
python3 - "${BENCH_DIR}/scores.json" "${SKILL}" "${score}" "${class}" "${RUNS}" <<'PY'
import json, sys
path, skill, score, cls, runs = sys.argv[1:6]
with open(path) as f:
    data = json.load(f)
data[skill] = {
    "score": float(score),
    "class": cls,
    "runs": int(runs),
    "source": "personal"
}
with open(path, "w") as f:
    json.dump(data, f, separators=(",", ":"))
PY

echo "${SKILL}: without=${without_rate} with=${with_rate} delta=${score} class=${class} (${RUNS} run(s))"
