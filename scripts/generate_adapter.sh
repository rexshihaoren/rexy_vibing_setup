#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 --runtime trae|cursor|codex [--target <repo-path>]"
  echo ""
  echo "Default behavior (no --target): generate adapter into this repo:"
  echo "  trae   -> ./.trae/skills"
  echo "  cursor -> ./.cursor/skills"
  echo "  codex  -> ./.agents/skills"
  echo ""
  echo "With --target: generate adapter into target repo:"
  echo "  trae   -> <target>/.trae/skills"
  echo "  cursor -> <target>/.cursor/skills"
  echo "  codex  -> <target>/.agents/skills"
}

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_DIRS=("${ROOT_DIR}/docs/ai/skills" "${ROOT_DIR}/docs/ai/incubator/skills")
TARGET_ROOT="${ROOT_DIR}"
RUNTIME=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --runtime)
      RUNTIME="${2:-}"
      if [[ -z "${RUNTIME}" ]]; then
        echo "--runtime requires a value" >&2
        exit 1
      fi
      shift 2
      ;;
    --target)
      TARGET_ROOT="${2:-}"
      if [[ -z "${TARGET_ROOT}" ]]; then
        echo "--target requires a value" >&2
        exit 1
      fi
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -z "${RUNTIME}" ]]; then
  echo "--runtime requires a value" >&2
  usage >&2
  exit 1
fi

if [[ ! -d "${TARGET_ROOT}" ]]; then
  mkdir -p "${TARGET_ROOT}"
fi
TARGET_ROOT="$(cd "${TARGET_ROOT}" && pwd)"

case "${RUNTIME}" in
  trae)
    RUNTIME_LABEL="Trae"
    TARGET_DIR="${TARGET_ROOT}/.trae/skills"
    REFRESH_COMMAND="scripts/generate_trae_adapter.sh --target <repo>"
    ;;
  cursor)
    RUNTIME_LABEL="Cursor"
    TARGET_DIR="${TARGET_ROOT}/.cursor/skills"
    REFRESH_COMMAND="scripts/generate_cursor_adapter.sh --target <repo>"
    ;;
  codex)
    RUNTIME_LABEL="Codex"
    TARGET_DIR="${TARGET_ROOT}/.agents/skills"
    REFRESH_COMMAND="scripts/generate_codex_adapter.sh --target <repo>"
    ;;
  *)
    echo "Invalid --runtime value: ${RUNTIME} (expected trae|cursor|codex)" >&2
    exit 1
    ;;
esac

if [[ ! -d "${SOURCE_DIRS[0]}" ]]; then
  echo "Source directory not found: ${SOURCE_DIRS[0]}" >&2
  exit 1
fi

mkdir -p "${TARGET_DIR}"

# Create symlinks for each item in every source dir (except README.md).
# Using absolute paths ensures links work when target repo is outside this setup repo.
for SOURCE_DIR in "${SOURCE_DIRS[@]}"; do
  [[ -d "${SOURCE_DIR}" ]] || continue
  for item in "${SOURCE_DIR}"/*; do
    [[ -e "$item" ]] || continue
    name=$(basename "$item")
    [[ "$name" == "README.md" ]] && continue

    target_item="${TARGET_DIR}/${name}"
    rm -rf "${target_item}"
    ln -s "$item" "${target_item}"
  done
done

# Remove stale items from target that no longer exist in any source dir.
for target_item in "${TARGET_DIR}"/*; do
  [[ -e "$target_item" || -L "$target_item" ]] || continue
  name=$(basename "$target_item")
  [[ "$name" == "README.md" ]] && continue

  found=false
  for SOURCE_DIR in "${SOURCE_DIRS[@]}"; do
    if [[ -e "${SOURCE_DIR}/${name}" ]]; then
      found=true
      break
    fi
  done
  if [[ "${found}" == "false" ]]; then
    rm -rf "${target_item}"
  fi
done

cat > "${TARGET_DIR}/README.md" <<EOF
# ${RUNTIME_LABEL} Skills Adapter (Linked)

This directory is a runtime adapter for ${RUNTIME_LABEL} using symlinks.
Do not edit files here manually; edit in canonical source instead.

Canonical source of truth:

- docs/ai/skills/
- docs/ai/incubator/skills/

To refresh this adapter, run:

- <path-to-rexy_vibing_setup>/${REFRESH_COMMAND}
EOF

echo "Linked skills:"
echo "  sources: ${SOURCE_DIRS[*]}"
echo "  target: ${TARGET_DIR}"
