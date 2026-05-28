#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <target-repo-path> [--mode personal|joint] [--ide trae|cursor|both]"
  echo ""
  echo "Options:"
  echo "  --mode MODE              Integration mode; if omitted, prompt once and persist locally"
  echo "  --ide trae|cursor|both   Which adapters to generate (default: both)"
}

require_cmd() {
  local cmd="$1"
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "Missing required command: ${cmd}" >&2
    exit 1
  fi
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CANON_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${SCRIPT_DIR}/lib/attach_common.sh"

TARGET_PATH=""
MODE=""
IDE="both"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      MODE="${2:-}"
      if [[ -z "${MODE}" ]]; then
        echo "--mode requires a value" >&2
        exit 1
      fi
      shift 2
      ;;
    --ide)
      IDE="${2:-}"
      if [[ -z "${IDE}" ]]; then
        echo "--ide requires a value" >&2
        exit 1
      fi
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --*)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      if [[ -n "${TARGET_PATH}" ]]; then
        echo "Only one target repo path is allowed." >&2
        usage >&2
        exit 1
      fi
      TARGET_PATH="$1"
      shift
      ;;
  esac
done

if [[ -z "${TARGET_PATH}" ]]; then
  usage >&2
  exit 1
fi

require_cmd bash
require_cmd cp
require_cmd rsync

TARGET_ROOT="$(resolve_target_root "${TARGET_PATH}")"

if [[ "${TARGET_ROOT}" == "${CANON_ROOT}" ]]; then
  echo "Target repo resolves to this setup repo; aborting self-attach." >&2
  exit 1
fi

prompt_for_mode() {
  local selected_mode
  while true; do
    printf "Agent integration mode (personal/joint): " >&2
    IFS= read -r selected_mode
    case "${selected_mode}" in
      personal|joint)
        echo "${selected_mode}"
        return 0
        ;;
      *)
        echo "Invalid mode: ${selected_mode:-<empty>} (expected personal|joint)" >&2
        ;;
    esac
  done
}

resolve_mode() {
  if [[ -n "${MODE}" ]]; then
    case "${MODE}" in
      personal|joint)
        echo "Using requested mode: ${MODE}"
        return 0
        ;;
      *)
        echo "Invalid --mode value: ${MODE} (expected personal|joint)" >&2
        exit 1
        ;;
    esac
  fi

  if MODE="$(read_agent_source_field "${TARGET_ROOT}" mode)"; then
    echo "Using persisted mode: ${MODE}"
    return 0
  fi

  MODE="$(prompt_for_mode)"
  echo "Selected mode: ${MODE}"
}

apply_policy_mode() {
  case "${MODE}" in
    personal)
      if [[ -e "${TARGET_ROOT}/AGENTS.md" ]]; then
        echo "Root AGENTS.md already present; kept existing file."
      else
        cp "${CANON_ROOT}/AGENTS.md" "${TARGET_ROOT}/AGENTS.md"
        echo "Installed root AGENTS.md for personal mode."
      fi
      ;;
    joint)
      echo "Joint mode selected; leaving root AGENTS.md untouched."
      ;;
    *)
      echo "Unsupported mode: ${MODE}" >&2
      exit 1
      ;;
  esac
}

sync_trae_adapter() {
  if [[ -d "${TARGET_ROOT}/.trae/skills" ]]; then
    echo "Refreshing Trae adapter."
  else
    echo "Creating Trae adapter."
  fi
  bash "${CANON_ROOT}/scripts/generate_trae_adapter.sh" --target "${TARGET_ROOT}"
}

sync_cursor_adapter() {
  if [[ -d "${TARGET_ROOT}/.cursor/skills" ]]; then
    echo "Refreshing Cursor adapter."
  else
    echo "Creating Cursor adapter."
  fi
  bash "${CANON_ROOT}/scripts/generate_cursor_adapter.sh" --target "${TARGET_ROOT}"
}

resolve_mode
write_agent_source "${TARGET_ROOT}" "${MODE}" "${CANON_ROOT}/AGENTS.md" "${CANON_ROOT}/docs/ai/skills"
ensure_local_exclude_patterns "${TARGET_ROOT}"
echo "Persisted mode metadata to .agent-source."
apply_policy_mode

case "${IDE}" in
  trae)
    sync_trae_adapter
    ;;
  cursor)
    sync_cursor_adapter
    ;;
  both)
    sync_trae_adapter
    sync_cursor_adapter
    ;;
  *)
    echo "Invalid --ide value: ${IDE} (expected trae|cursor|both)" >&2
    exit 1
    ;;
esac

echo "Attach complete."
echo "Target: ${TARGET_ROOT}"
echo "Mode: ${MODE}"
echo "Generated: ${IDE}"
