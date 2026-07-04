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
SOURCE_DIR="${ROOT_DIR}/docs/ai/skills"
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

if [[ ! -d "${SOURCE_DIR}" ]]; then
  echo "Source directory not found: ${SOURCE_DIR}" >&2
  exit 1
fi

mkdir -p "${TARGET_DIR}"

# Keep target in sync with canonical source, but do not duplicate canonical README.
rsync -a --delete --exclude "README.md" "${SOURCE_DIR}/" "${TARGET_DIR}/"

cat > "${TARGET_DIR}/README.md" <<EOF
# ${RUNTIME_LABEL} Skills Adapter (Generated)

This directory is a generated runtime adapter for ${RUNTIME_LABEL}.
Do not edit files here manually.

Canonical source of truth:

- docs/ai/skills/

To refresh this adapter, run:

- <path-to-rexy_vibing_setup>/${REFRESH_COMMAND}
EOF

echo "Synced skills:"
echo "  source: ${SOURCE_DIR}"
echo "  target: ${TARGET_DIR}"
