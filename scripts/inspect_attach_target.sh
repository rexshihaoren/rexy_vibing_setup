#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <target-repo-path>"
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/attach_common.sh"

if [[ $# -ne 1 ]]; then
  usage >&2
  exit 1
fi

TARGET_ROOT="$(resolve_target_root "$1")"

if policy_file="$(find_existing_policy_file "${TARGET_ROOT}")"; then
  echo "Policy file: ${policy_file}"
else
  echo "Policy file: none"
fi

if persisted_mode="$(read_agent_source_field "${TARGET_ROOT}" mode)"; then
  echo "Agent integration mode: ${persisted_mode}"
else
  echo "Agent integration mode: none"
fi

if managed_paths="$(collect_managed_paths "${TARGET_ROOT}")"; then
  echo "Managed paths tracked by this setup:"
  printf "%s\n" "${managed_paths}"
else
  echo "Managed paths tracked by this setup: none"
fi

signals="$(collect_agent_signals "${TARGET_ROOT}")"
if [[ -n "${signals}" ]]; then
  echo "Agent-aware signals:"
  printf "%s\n" "${signals}"
else
  echo "Agent-aware signals: none"
fi
