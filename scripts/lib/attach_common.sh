#!/usr/bin/env bash

AGENT_POLICY_FILE="AGENTS.md"
AGENT_SOURCE_FILE=".agent-source"
LEGACY_AGENT_FILE_PATHS=(
  AGENT.md
  CLAUDE.md
  CURSOR.md
  .cursorrules
)
AGENT_SIGNAL_PATHS=(
  AGENTS.md
  .agent-source
  .agents/skills
  docs/ai/skills
  .cursor/skills
  .trae/skills
)

resolve_target_root() {
  local target_path="$1"
  local target_root

  target_root="$(cd "${target_path}" 2>/dev/null && pwd || true)"
  if [[ -z "${target_root}" ]]; then
    mkdir -p "${target_path}"
    target_root="$(cd "${target_path}" && pwd)"
  fi

  echo "${target_root}"
}

find_existing_policy_file() {
  local target_root="$1"
  if [[ -e "${target_root}/${AGENT_POLICY_FILE}" ]]; then
    echo "${AGENT_POLICY_FILE}"
    return 0
  fi
  return 1
}

collect_agent_signals() {
  local target_root="$1"
  local signal_path

  for signal_path in "${AGENT_SIGNAL_PATHS[@]}"; do
    if [[ -e "${target_root}/${signal_path}" ]]; then
      if [[ -d "${target_root}/${signal_path}" ]]; then
        echo "- ${signal_path}/"
      else
        echo "- ${signal_path}"
      fi
    fi
  done
}

read_agent_source_field() {
  local target_root="$1"
  local field_name="$2"
  local source_file="${target_root}/${AGENT_SOURCE_FILE}"

  if [[ ! -f "${source_file}" ]]; then
    return 1
  fi

  awk -F= -v key="${field_name}" '$1 == key { print substr($0, index($0, "=") + 1); found=1 } END { exit(found ? 0 : 1) }' "${source_file}"
}

write_agent_source() {
  local target_root="$1"
  local mode="$2"
  local policy_source="$3"
  local skills_source="$4"
  local managed_paths="$5"
  local source_file="${target_root}/${AGENT_SOURCE_FILE}"

  cat > "${source_file}" <<EOF
mode=${mode}
policy_source=${policy_source}
skills_source=${skills_source}
managed_paths=${managed_paths}
EOF
}

managed_paths_contains() {
  local managed_paths="${1:-}"
  local needle="$2"
  local path
  local old_ifs="${IFS}"

  IFS=':'
  for path in ${managed_paths}; do
    if [[ "${path}" == "${needle}" ]]; then
      IFS="${old_ifs}"
      return 0
    fi
  done
  IFS="${old_ifs}"
  return 1
}

append_managed_path() {
  local managed_paths="${1:-}"
  local path="$2"

  if [[ -z "${managed_paths}" ]]; then
    echo "${path}"
    return 0
  fi

  if managed_paths_contains "${managed_paths}" "${path}"; then
    echo "${managed_paths}"
    return 0
  fi

  echo "${managed_paths}:${path}"
}

collect_managed_paths() {
  local target_root="$1"
  local managed_paths
  local path
  local old_ifs="${IFS}"

  if ! managed_paths="$(read_agent_source_field "${target_root}" managed_paths)"; then
    return 1
  fi

  IFS=':'
  for path in ${managed_paths}; do
    [[ -n "${path}" ]] || continue
    if [[ -d "${target_root}/${path}" ]]; then
      echo "- ${path}/"
    else
      echo "- ${path}"
    fi
  done
  IFS="${old_ifs}"
}

collect_legacy_agent_files() {
  local target_root="$1"
  local path

  for path in "${LEGACY_AGENT_FILE_PATHS[@]}"; do
    if [[ -e "${target_root}/${path}" ]]; then
      echo "${path}"
    fi
  done
}

ensure_local_exclude_patterns() {
  local target_root="$1"
  local exclude_file="${target_root}/.git/info/exclude"
  local pattern

  if [[ ! -d "${target_root}/.git" ]]; then
    return 0
  fi

  mkdir -p "$(dirname "${exclude_file}")"
  touch "${exclude_file}"

  for pattern in ".agent-source" ".agent-skill-usage.json" ".agents/" ".cursor/" ".trae/"; do
    if ! grep -Fxq -- "${pattern}" "${exclude_file}"; then
      echo "${pattern}" >> "${exclude_file}"
    fi
  done
}
