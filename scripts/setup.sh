#!/usr/bin/env bash
# Links this clone's skills and working rules into each agent's personal folder.
#
#   setup.sh install      make the links match skills.list; safe to run again
#   setup.sh status       show what's linked, missing, broken or in conflict
#   setup.sh uninstall    remove only this setup's links and import file
#
# Exit codes: 0 all in place, 1 something needs you, 2 nothing was attempted.
set -uo pipefail

# real_dir <dir>: its true path. Bash's own pwd keeps the letter case you typed.
real_dir() { (cd "$1" 2>/dev/null && env -u PWD /bin/pwd -P); }

ROOT="$(real_dir "$(dirname "${BASH_SOURCE[0]}")/..")" || exit 2
SKILLS_REL="docs/ai/skills"
RULES_REL="policy/personal.md"
LIST="${ROOT}/skills.list"
PROBLEMS=0
REMOVED=0

say() { printf '%s\n' "$*"; }
problem() { say "needs you: $*"; PROBLEMS=$((PROBLEMS + 1)); }
stop() { say "stopped, nothing changed: $*" >&2; exit 2; }

# delete <path>: true only if it's really gone. -f so a read-only file doesn't prompt.
delete() { rm -f "$1" && [[ ! -e "$1" && ! -L "$1" ]]; }
removed() { say "removed $1"; REMOVED=$((REMOVED + 1)); }

[[ "${HOME:-}" == /* ]] || stop "HOME is not set"
SHARED_DIR="${HOME}/.agents/skills"
CLAUDE_DIR="${HOME}/.claude/skills"
CODEX_RULES="${HOME}/.codex/AGENTS.override.md"
SHARED_RULES="${HOME}/.agents/AGENTS.md"
CLAUDE_MD="${HOME}/.claude/CLAUDE.md"
CODEX_MD="${HOME}/.codex/AGENTS.md"
IMPORT="@${ROOT}/${RULES_REL}"

# --- links -----------------------------------------------------------------

# link_state <path> <rel>: absent, own, moved (its clone folder is gone) or other.
link_state() {
  local path="$1" rel="$2" target
  if [[ ! -L "${path}" ]]; then
    if [[ -e "${path}" ]]; then echo other; else echo absent; fi
    return
  fi
  target="$(readlink "${path}")"
  if [[ "${target}" == "${ROOT}/${rel}" ]]; then
    echo own
  elif [[ "${target}" == /*"/${rel}" && ! -e "${target%"/${rel}"}" ]]; then
    echo moved
  else
    echo other
  fi
}

# folder_ok <dir>: false if links can't safely go in <dir>, because part of its
# path is a file, unreadable, a broken link, or leads back into this clone.
folder_ok() {
  local dir="$1" real
  while [[ ! -e "${dir}" && ! -L "${dir}" ]]; do dir="$(dirname "${dir}")"; done
  real="$(real_dir "${dir}")" || return 1
  [[ -r "${dir}" && "${real}/" != "${ROOT}/"* ]]
}

place_link() {
  local path="$1" rel="$2" old=""
  case "$(link_state "${path}" "${rel}")" in
    own) return ;;
    other) problem "${path} already exists and isn't this setup's; left alone"; return ;;
    moved) old="$(readlink "${path}")"; delete "${path}" || { problem "couldn't replace ${path}"; return; } ;;
  esac
  if mkdir -p "$(dirname "${path}")" && ln -s "${ROOT}/${rel}" "${path}"; then
    say "linked ${path}${old:+ (was ${old})}"
  else
    problem "couldn't link ${path}"
  fi
}

remove_link() {
  local path="$1" rel="$2"
  case "$(link_state "${path}" "${rel}")" in
    own) if delete "${path}"; then removed "${path}"; else problem "couldn't remove ${path}"; fi ;;
    moved) problem "${path} points to a clone that is gone ($(readlink "${path}")); left alone" ;;
  esac
}

show_link() {
  local path="$1" rel="$2"
  case "$(link_state "${path}" "${rel}")" in
    own) if [[ -e "${path}" ]]; then say "ok ${path}"; else problem "${path} points to a file that is missing from this clone"; fi ;;
    absent) problem "${path} is missing; run install" ;;
    moved) problem "${path} points to a clone that is gone; run install" ;;
    other) problem "${path} exists and isn't this setup's" ;;
  esac
}

# --- skills ----------------------------------------------------------------

LISTED_SHARED=" "
LISTED_CLAUDE=" "

read_list() {
  local name where extra n=0
  [[ -r "${LIST}" ]] || stop "skills.list is missing"
  while read -r name where extra || [[ -n "${name}" ]]; do
    n=$((n + 1))
    [[ -z "${name}" || "${name}" == \#* ]] && continue
    [[ "${name}" =~ ^[a-z0-9][a-z0-9-]*$ ]] || stop "skills.list line ${n}: bad skill name '${name}'"
    [[ -z "${extra}" ]] || stop "skills.list line ${n}: too many words"
    [[ -r "${ROOT}/${SKILLS_REL}/${name}/SKILL.md" ]] || stop "skills.list line ${n}: no skill called '${name}'"
    [[ "${LISTED_SHARED}" != *" ${name} "* ]] || stop "skills.list line ${n}: '${name}' is listed twice"
    case "${where}" in
      shared) ;;
      both) LISTED_CLAUDE+="${name} " ;;
      *) stop "skills.list line ${n}: '${where}' should be shared or both" ;;
    esac
    LISTED_SHARED+="${name} "
  done < "${LIST}"
  [[ "${LISTED_SHARED}" != " " ]] || stop "skills.list names no skills; to remove everything use uninstall"
}

# each_skill <install|status|uninstall> <dir> <listed>
each_skill() {
  local action="$1" dir="$2" listed="$3" name path state
  if ! folder_ok "${dir}"; then
    problem "${dir} isn't a folder this setup can use; left alone"
    return
  fi
  if [[ "${action}" != uninstall ]]; then
    for name in ${listed}; do
      if [[ "${action}" == install ]]; then place_link "${dir}/${name}" "${SKILLS_REL}/${name}"
      else show_link "${dir}/${name}" "${SKILLS_REL}/${name}"; fi
    done
  fi
  for path in "${dir}"/*; do
    [[ -L "${path}" ]] || continue
    name="$(basename "${path}")"
    [[ "${action}" == uninstall || "${listed}" != *" ${name} "* ]] || continue
    if [[ "${action}" == status ]]; then
      state="$(link_state "${path}" "${SKILLS_REL}/${name}")"
      [[ "${state}" == own ]] && problem "${path} is no longer in skills.list; run install"
      [[ "${state}" == moved ]] && problem "${path} points to a clone that is gone, and isn't in skills.list"
    else
      remove_link "${path}" "${SKILLS_REL}/${name}"
    fi
  done
}

# --- working rules ---------------------------------------------------------

each_rules_link() {
  local action="$1" path
  for path in "${CODEX_RULES}" "${SHARED_RULES}"; do
    if ! folder_ok "$(dirname "${path}")"; then
      problem "$(dirname "${path}") isn't a folder this setup can use; left alone"
      continue
    fi
    case "${action}" in
      install) place_link "${path}" "${RULES_REL}" ;;
      status) show_link "${path}" "${RULES_REL}" ;;
      uninstall) remove_link "${path}" "${RULES_REL}" ;;
    esac
  done
}

# old_import: the import line in CLAUDE.md of a clone that is gone, if any.
old_import() {
  local line clone
  while IFS= read -r line || [[ -n "${line}" ]]; do
    [[ "${line}" == "@/"*"/${RULES_REL}" ]] || continue
    clone="${line#@}"; clone="${clone%"/${RULES_REL}"}"
    [[ -e "${clone}" ]] || { printf '%s\n' "${line}"; return; }
  done < "${CLAUDE_MD}"
}

# claude_md_is_only <line>: a real file holding that line and nothing else.
claude_md_is_only() {
  [[ ! -L "${CLAUDE_MD}" && "$(grep -v '^[[:space:]]*$' "${CLAUDE_MD}")" == "$1" ]]
}

write_import() {
  if mkdir -p "$(dirname "${CLAUDE_MD}")" && printf '%s\n' "${IMPORT}" > "${CLAUDE_MD}"; then say "$1 ${CLAUDE_MD}"
  else problem "couldn't write ${CLAUDE_MD}"; fi
}

claude_md() {
  local action="$1" old=""
  if ! folder_ok "$(dirname "${CLAUDE_MD}")"; then
    problem "$(dirname "${CLAUDE_MD}") isn't a folder this setup can use; left alone"
    return
  fi
  if [[ ! -e "${CLAUDE_MD}" && ! -L "${CLAUDE_MD}" ]]; then
    case "${action}" in
      install) write_import wrote ;;
      status) problem "${CLAUDE_MD} is missing; run install" ;;
    esac
    return
  fi
  if [[ ! -f "${CLAUDE_MD}" || ! -r "${CLAUDE_MD}" ]]; then
    [[ "${action}" == uninstall ]] || problem "${CLAUDE_MD} can't be read; it should contain: ${IMPORT}"
    return
  fi
  old="$(old_import)"
  if grep -qxF -- "${IMPORT}" "${CLAUDE_MD}"; then
    if [[ -n "${old}" && "${action}" != uninstall ]]; then problem "${CLAUDE_MD} also has a broken import; remove this line: ${old}"
    elif [[ "${action}" == status && ! -r "${ROOT}/${RULES_REL}" ]]; then problem "${CLAUDE_MD} imports a file that is missing from this clone"
    elif [[ "${action}" == status ]]; then say "ok ${CLAUDE_MD}"
    elif [[ "${action}" == uninstall ]]; then
      if ! claude_md_is_only "${IMPORT}"; then problem "${CLAUDE_MD} has other content or is a link; remove this line yourself: ${IMPORT}"
      elif delete "${CLAUDE_MD}"; then removed "${CLAUDE_MD}"
      else problem "couldn't remove ${CLAUDE_MD}"; fi
    fi
    return
  fi
  if [[ -n "${old}" ]]; then
    if [[ "${action}" == install ]] && claude_md_is_only "${old}"; then write_import "updated"
    elif [[ "${action}" == uninstall ]]; then problem "${CLAUDE_MD} imports from a clone that is gone; left alone: ${old}"
    else problem "${CLAUDE_MD} has a broken import. Replace ${old} with ${IMPORT}"; fi
  elif [[ "${action}" != uninstall ]]; then
    problem "${CLAUDE_MD} is yours, so it was left alone. Add this line to it: ${IMPORT}"
  elif grep -qF -- "/${RULES_REL}" "${CLAUDE_MD}"; then
    problem "${CLAUDE_MD} mentions ${RULES_REL}, but not as this setup wrote it; left alone"
  fi
}

# --- status warnings -------------------------------------------------------

warnings() {
  local branch
  branch="$(git -C "${ROOT}" branch --show-current 2>/dev/null)"
  [[ "${branch}" == main ]] || say "warning: this clone is on '${branch}', not main, and every agent uses what's checked out"
  if [[ -n "$(git -C "${ROOT}" status --porcelain -- "${SKILLS_REL}" policy skills.list 2>/dev/null)" ]]; then
    say "warning: uncommitted changes to skills or rules are already live"
  fi
  if [[ -r "${CODEX_MD}" ]] && grep -qvE '^[[:space:]]*$|^@.*RTK\.md[[:space:]]*$' "${CODEX_MD}"; then
    say "warning: Codex ignores ${CODEX_MD} while the override link exists, and it has more than RTK's line"
  fi
}

# --- main ------------------------------------------------------------------

run() {
  each_skill "$1" "${SHARED_DIR}" "${LISTED_SHARED}"
  if [[ "${SHARED_DIR}" -ef "${CLAUDE_DIR}" ]]; then
    [[ "$1" == uninstall ]] || problem "${SHARED_DIR} and ${CLAUDE_DIR} are the same folder, so Claude Code sees every shared skill"
  else
    each_skill "$1" "${CLAUDE_DIR}" "${LISTED_CLAUDE}"
  fi
  each_rules_link "$1"
  claude_md "$1"
}

[[ $# -eq 1 ]] || stop "usage: setup.sh install|status|uninstall"
case "$1" in
  install)
    [[ ! -f "${ROOT}/.git" ]] || stop "this is a git worktree; run it from the main clone"
    [[ "${ROOT}" != *[[:space:]]* ]] || stop "the clone's path has a space in it, which Claude Code's import can't use"
    [[ -r "${ROOT}/${RULES_REL}" ]] || stop "${RULES_REL} is missing"
    read_list
    run install
    warnings
    say "Cursor and Trae: paste ${ROOT}/${RULES_REL} into their personal rules, and again after editing it."
    ;;
  status)
    read_list
    run status
    warnings
    ;;
  uninstall)
    run uninstall
    [[ "${REMOVED}" -gt 0 ]] || say "removed nothing: no links here belong to this clone, ${ROOT}"
    ;;
  *) stop "usage: setup.sh install|status|uninstall" ;;
esac

[[ "${PROBLEMS}" -eq 0 ]] || exit 1
