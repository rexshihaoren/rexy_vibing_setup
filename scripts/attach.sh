#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <target-repo-path> [--mode personal|joint] [--ide trae|cursor|codex|both]"
  echo ""
  echo "Options:"
  echo "  --mode MODE              Integration mode; if omitted, prompt once and persist locally"
  echo "  --ide trae|cursor|codex|both   Which adapters to generate (default: both)"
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
require_cmd rm
require_cmd rsync

TARGET_ROOT="$(resolve_target_root "${TARGET_PATH}")"
PREVIOUS_MANAGED_PATHS=""
MANAGED_PATHS=".agent-source"
MANAGE_ROOT_AGENTS="false"

if [[ "${TARGET_ROOT}" == "${CANON_ROOT}" ]]; then
  echo "Target repo resolves to this setup repo; aborting self-attach." >&2
  exit 1
fi

if previous_managed_paths="$(read_agent_source_field "${TARGET_ROOT}" managed_paths)"; then
  PREVIOUS_MANAGED_PATHS="${previous_managed_paths}"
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

mark_managed_path() {
  local path="$1"
  MANAGED_PATHS="$(append_managed_path "${MANAGED_PATHS}" "${path}")"
}

preserve_previously_managed_paths() {
  local path

  for path in AGENTS.md .agents/skills .trae/skills .cursor/skills; do
    if managed_paths_contains "${PREVIOUS_MANAGED_PATHS}" "${path}" && [[ -e "${TARGET_ROOT}/${path}" ]]; then
      mark_managed_path "${path}"
    fi
  done
}

apply_policy_mode() {
  case "${MODE}" in
    personal)
      if [[ -e "${TARGET_ROOT}/AGENTS.md" ]]; then
        echo "Root AGENTS.md already present; kept existing file."
        if managed_paths_contains "${PREVIOUS_MANAGED_PATHS}" "AGENTS.md"; then
          MANAGE_ROOT_AGENTS="true"
        fi
      else
        cp "${CANON_ROOT}/AGENTS.md" "${TARGET_ROOT}/AGENTS.md"
        echo "Installed root AGENTS.md for personal mode."
        MANAGE_ROOT_AGENTS="true"
      fi
      ;;
    joint)
      echo "Joint mode selected; leaving root AGENTS.md untouched."
      if managed_paths_contains "${PREVIOUS_MANAGED_PATHS}" "AGENTS.md" && [[ -e "${TARGET_ROOT}/AGENTS.md" ]]; then
        MANAGE_ROOT_AGENTS="true"
      fi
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
  mark_managed_path ".trae/skills"
}

sync_cursor_adapter() {
  if [[ -d "${TARGET_ROOT}/.cursor/skills" ]]; then
    echo "Refreshing Cursor adapter."
  else
    echo "Creating Cursor adapter."
  fi
  bash "${CANON_ROOT}/scripts/generate_cursor_adapter.sh" --target "${TARGET_ROOT}"
  mark_managed_path ".cursor/skills"
}

sync_codex_adapter() {
  if [[ -d "${TARGET_ROOT}/.agents/skills" ]]; then
    echo "Refreshing Codex adapter."
  else
    echo "Creating Codex adapter."
  fi
  bash "${CANON_ROOT}/scripts/generate_codex_adapter.sh" --target "${TARGET_ROOT}"
  mark_managed_path ".agents/skills"
}

generated_adapters_summary() {
  case "$1" in
    trae|cursor|codex)
      echo "$1"
      ;;
    both)
      echo "codex, trae, cursor"
      ;;
    *)
      echo "$1"
      ;;
  esac
}

handle_legacy_agent_files() {
  local legacy_files="$1"
  local answer
  local path

  if [[ -z "${legacy_files}" ]]; then
    return 0
  fi

  echo "Legacy agent files detected:"
  while IFS= read -r path; do
    [[ -n "${path}" ]] || continue
    echo "- ${path}"
  done <<< "${legacy_files}"

  if [[ ! -t 0 || ! -t 1 ]]; then
    echo "Non-interactive run; kept legacy agent files."
    return 0
  fi

  while true; do
    printf "Delete these legacy agent files? [y/N]: " >&2
    if ! IFS= read -r answer; then
      echo "Kept legacy agent files."
      return 0
    fi

    case "${answer}" in
      y|Y|yes|YES)
        while IFS= read -r path; do
          [[ -n "${path}" ]] || continue
          rm -rf "${TARGET_ROOT}/${path}"
        done <<< "${legacy_files}"
        echo "Deleted legacy agent files."
        return 0
        ;;
      ""|n|N|no|NO)
        echo "Kept legacy agent files."
        return 0
        ;;
      *)
        echo "Invalid response: ${answer} (expected y or n)" >&2
        ;;
    esac
  done
}

resolve_mode
preserve_previously_managed_paths
ensure_local_exclude_patterns "${TARGET_ROOT}"
apply_policy_mode

if [[ "${MANAGE_ROOT_AGENTS}" == "true" ]]; then
  mark_managed_path "AGENTS.md"
fi

case "${IDE}" in
  trae)
    sync_trae_adapter
    ;;
  cursor)
    sync_cursor_adapter
    ;;
  codex)
    sync_codex_adapter
    ;;
  both)
    sync_codex_adapter
    sync_trae_adapter
    sync_cursor_adapter
    ;;
  *)
    echo "Invalid --ide value: ${IDE} (expected trae|cursor|codex|both)" >&2
    exit 1
    ;;
esac

legacy_files="$(collect_legacy_agent_files "${TARGET_ROOT}")"
handle_legacy_agent_files "${legacy_files}"
write_agent_source "${TARGET_ROOT}" "${MODE}" "${CANON_ROOT}/AGENTS.md" "${CANON_ROOT}/docs/ai/skills" "${MANAGED_PATHS}"
echo "Persisted mode metadata to .agent-source."
echo "Attach complete."
echo "Target: ${TARGET_ROOT}"
echo "Mode: ${MODE}"
echo "Generated adapters: $(generated_adapters_summary "${IDE}")"
