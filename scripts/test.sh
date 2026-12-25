#!/usr/bin/env bash
# Tests for this repo. Everything runs on a temporary copy of the repo with a
# temporary home folder; the real home is never touched.
# Usage: test.sh [case ...]
set -uo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d)" || exit 1
TMP="$(cd "${TMP}" && pwd -P)" || exit 1
trap 'rm -rf "${TMP:?}"' EXIT

RULES="policy/personal.md"
SKILLS="docs/ai/skills"

# --- helpers ---------------------------------------------------------------

fail() { echo "    $*" >&2; exit 1; }

in_repo_git() { git -C "$1" -c user.name=Test -c user.email=test@example.com "${@:2}"; }

make_template() {
  mkdir -p "${TMP}/template"
  (cd "${SRC}" && git ls-files -co --exclude-standard -z |
    while IFS= read -r -d '' f; do [[ -e "${f}" || -L "${f}" ]] && printf '%s\0' "${f}"; done |
    tar -cf - --null -T -) | tar -xf - -C "${TMP}/template"
  git -C "${TMP}/template" init -q
  git -C "${TMP}/template" symbolic-ref HEAD refs/heads/main
  in_repo_git "${TMP}/template" add -A
  in_repo_git "${TMP}/template" commit -qm seed
}

new_case() {
  CASE_DIR="${TMP}/$1"
  REPO="${CASE_DIR}/repo"
  FAKE_HOME="${CASE_DIR}/home"
  mkdir -p "${FAKE_HOME}"
  cp -R "${TMP}/template" "${REPO}"
}

run_from() {
  local repo="$1"; shift
  case "${FAKE_HOME}" in "${TMP}"/*) ;; *) fail "refusing to run outside the temp folder" ;; esac
  OUT="$(env -i HOME="${FAKE_HOME}" PATH="${PATH}" bash "${repo}/scripts/setup.sh" "$@" 2>&1)"
  CODE=$?
}
run_setup() { run_from "${REPO}" "$@"; }

# snapshot <dir> [files]: every path, link target and checksum. "files" skips folders.
snapshot() {
  python3 -I - "$@" <<'PY'
import hashlib, os, sys
root, files_only = sys.argv[1], len(sys.argv) > 2
for d, dirs, names in os.walk(root):
    dirs[:] = sorted(x for x in dirs if x != '.git')
    for n in sorted(dirs + names):
        p = os.path.join(d, n); rel = os.path.relpath(p, root)
        if os.path.islink(p): print(rel, '->', os.readlink(p))
        elif os.path.isdir(p):
            if not files_only: print(rel + '/')
        else: print(rel, hashlib.sha256(open(p, 'rb').read()).hexdigest())
PY
}

want_code() { [[ "${CODE}" == "$1" ]] || fail "exit ${CODE}, wanted $1. Output: ${OUT}"; }
want_out() { case "${OUT}" in *"$1"*) ;; *) fail "output lacks '$1': ${OUT}" ;; esac; }
want_no_out() { case "${OUT}" in *"$1"*) fail "output should not have '$1': ${OUT}" ;; esac; }
want_same() { [[ "$1" == "$2" ]] || fail "$3 changed: $(diff <(echo "$1") <(echo "$2"))"; }
want_link() { [[ -L "$1" && "$(readlink "$1")" == "$2" ]] || fail "$1 is not a link to $2"; }
want_gone() { [[ ! -e "$1" && ! -L "$1" ]] || fail "$1 still exists"; }
want_text() { [[ "$(cat "$1")" == "$2" ]] || fail "$1 holds: $(cat "$1")"; }

# --- skills ----------------------------------------------------------------

case_fresh_install() {
  run_setup install; want_code 0
  local s
  for s in caveman grill-me tdd diagnose; do
    want_link "${FAKE_HOME}/.agents/skills/${s}" "${REPO}/${SKILLS}/${s}"
    [[ -r "${FAKE_HOME}/.agents/skills/${s}/SKILL.md" ]] || fail "${s} not readable"
  done
  [[ "$(ls "${FAKE_HOME}/.agents/skills" | tr '\n' ' ')" == "caveman diagnose grill-me tdd " ]] || fail "extra shared skills"
  [[ "$(ls "${FAKE_HOME}/.claude/skills" | tr '\n' ' ')" == "caveman grill-me " ]] || fail "wrong Claude skills"
  [[ -r "${FAKE_HOME}/.claude/skills/caveman/SKILL.md" ]] || fail "Claude caveman not readable"
  run_setup status; want_code 0
}

case_second_install_changes_nothing() {
  run_setup install; want_code 0
  local before; before="$(snapshot "${FAKE_HOME}")"
  run_setup install; want_code 0
  want_same "${before}" "$(snapshot "${FAKE_HOME}")" home
}

case_conflicts_left_alone() {
  local d="${FAKE_HOME}/.agents/skills"
  mkdir -p "${d}/tdd" "${CASE_DIR}/elsewhere"
  echo mine > "${d}/tdd/SKILL.md"; echo mine > "${d}/caveman"; ln -s "${CASE_DIR}/elsewhere" "${d}/grill-me"
  run_setup install; want_code 1
  want_text "${d}/tdd/SKILL.md" mine; want_text "${d}/caveman" mine
  want_link "${d}/grill-me" "${CASE_DIR}/elsewhere"
  want_link "${d}/diagnose" "${REPO}/${SKILLS}/diagnose"
  want_out "${d}/tdd"; want_out "${d}/caveman"; want_out "${d}/grill-me"
  run_setup status; want_code 1
  run_setup uninstall; want_code 0
  want_text "${d}/caveman" mine; want_link "${d}/grill-me" "${CASE_DIR}/elsewhere"
}

case_dropped_skill_removed() {
  run_setup install
  grep -v '^tdd' "${REPO}/skills.list" > "${CASE_DIR}/list"; cp "${CASE_DIR}/list" "${REPO}/skills.list"
  run_setup status; want_code 1; want_out tdd
  run_setup install; want_code 0; want_out tdd
  want_gone "${FAKE_HOME}/.agents/skills/tdd"
  want_link "${FAKE_HOME}/.agents/skills/diagnose" "${REPO}/${SKILLS}/diagnose"
}

case_own_broken_link_removed() {
  run_setup install
  ln -s "${REPO}/${SKILLS}/gone" "${FAKE_HOME}/.claude/skills/gone"
  run_setup status; want_code 1; want_out "skills/gone"
  run_setup install; want_code 0; want_gone "${FAKE_HOME}/.claude/skills/gone"
}

case_moved_clone_install() {
  run_setup install
  mv "${REPO}" "${CASE_DIR}/new"
  run_from "${CASE_DIR}/new" status; want_code 1
  run_from "${CASE_DIR}/new" install; want_code 0; want_out "${REPO}/${SKILLS}/tdd"
  want_link "${FAKE_HOME}/.agents/skills/tdd" "${CASE_DIR}/new/${SKILLS}/tdd"
  want_link "${FAKE_HOME}/.codex/AGENTS.override.md" "${CASE_DIR}/new/${RULES}"
}

case_moved_clone_uninstall() {
  run_setup install
  mv "${REPO}" "${CASE_DIR}/new"
  local before; before="$(snapshot "${FAKE_HOME}")"
  run_from "${CASE_DIR}/new" uninstall; want_code 1
  want_out "${FAKE_HOME}/.agents/skills/tdd"; want_out "${FAKE_HOME}/.codex/AGENTS.override.md"
  want_same "${before}" "$(snapshot "${FAKE_HOME}")" home
}

case_moved_clone_dropped_skill() {
  run_setup install
  mv "${REPO}" "${CASE_DIR}/new"
  grep -v '^tdd' "${CASE_DIR}/new/skills.list" > "${CASE_DIR}/list"; cp "${CASE_DIR}/list" "${CASE_DIR}/new/skills.list"
  run_from "${CASE_DIR}/new" install; want_code 1; want_out "${FAKE_HOME}/.agents/skills/tdd"
  want_link "${FAKE_HOME}/.agents/skills/tdd" "${REPO}/${SKILLS}/tdd"
}

case_second_clone_is_conflict() {
  run_setup install
  cp -R "${REPO}" "${CASE_DIR}/second"
  local before; before="$(snapshot "${FAKE_HOME}")"
  run_from "${CASE_DIR}/second" install; want_code 1
  want_same "${before}" "$(snapshot "${FAKE_HOME}")" home
  run_from "${CASE_DIR}/second" uninstall; want_code 1; want_out "${FAKE_HOME}/.claude/CLAUDE.md"
  want_same "${before}" "$(snapshot "${FAKE_HOME}")" home
}

case_uninstall_with_nothing_says_so() {
  run_setup uninstall; want_code 0; want_out "nothing"
}

case_typed_in_other_letter_case() {
  local typed="${CASE_DIR}/REPO"
  [[ -e "${typed}" ]] || return 0 # case-sensitive disk
  run_from "${typed}" install; want_code 0
  want_link "${FAKE_HOME}/.agents/skills/tdd" "${REPO}/${SKILLS}/tdd"
  run_setup status; want_code 0
  run_setup uninstall
  rm -r "${FAKE_HOME}/.agents"; ln -s "${typed}/docs" "${FAKE_HOME}/.agents"
  local before; before="$(snapshot "${REPO}")"
  run_setup install; want_code 1; want_out "${FAKE_HOME}/.agents"
  want_same "${before}" "$(snapshot "${REPO}")" repo
}

case_both_skill_folders_are_one() {
  mkdir -p "${FAKE_HOME}/.claude" "${FAKE_HOME}/.agents/skills"
  ln -s ../.agents/skills "${FAKE_HOME}/.claude/skills"
  run_setup install; want_code 1; want_out "same folder"
  want_link "${FAKE_HOME}/.agents/skills/tdd" "${REPO}/${SKILLS}/tdd"
  want_link "${FAKE_HOME}/.agents/skills/diagnose" "${REPO}/${SKILLS}/diagnose"
}

case_broken_folder_link() {
  ln -s "${CASE_DIR}/absent" "${FAKE_HOME}/.agents"
  run_setup install; want_code 1; want_out "${FAKE_HOME}/.agents"
  want_link "${FAKE_HOME}/.agents" "${CASE_DIR}/absent"; want_gone "${CASE_DIR}/absent"
}

case_unreadable_folder_reported() {
  run_setup install; chmod 333 "${FAKE_HOME}/.agents/skills"
  run_setup uninstall
  chmod 755 "${FAKE_HOME}/.agents/skills"
  want_code 1; want_out "${FAKE_HOME}/.agents/skills"
}

case_uninstall_restores() {
  mkdir -p "${FAKE_HOME}/.claude/skills/synced/x" "${FAKE_HOME}/.claude/skills/.trash" "${FAKE_HOME}/.agents/skills/other" "${FAKE_HOME}/.codex"
  echo a > "${FAKE_HOME}/.claude/skills/synced/x/SKILL.md"; echo b > "${FAKE_HOME}/.agents/skills/other/SKILL.md"
  echo c > "${FAKE_HOME}/.claude/skills/.trash/y"; echo d > "${FAKE_HOME}/.codex/AGENTS.md"
  ln -s /nowhere "${FAKE_HOME}/.agents/skills/dangling"
  local before; before="$(snapshot "${FAKE_HOME}" files)"
  run_setup install; want_code 0
  run_setup uninstall; want_code 0
  want_same "${before}" "$(snapshot "${FAKE_HOME}" files)" home
}

case_worktree_refused() {
  in_repo_git "${REPO}" worktree add -q "${CASE_DIR}/wt" -b try 2>/dev/null || fail "worktree setup"
  run_from "${CASE_DIR}/wt" install; want_code 2; want_out worktree
  [[ -z "$(snapshot "${FAKE_HOME}")" ]] || fail "home changed"
}

case_bad_list_changes_nothing() {
  local bad
  for bad in 'nosuch both' 'tdd claud' '../x both' 'tdd' 'tdd shared extra' $'tdd shared\ntdd both' '# only a comment'; do
    printf '%s\n' "${bad}" > "${REPO}/skills.list"
    run_setup install; want_code 2; want_out skills.list
    [[ -z "$(snapshot "${FAKE_HOME}")" ]] || fail "home changed for '${bad}'"
  done
  rm "${REPO}/skills.list"
  run_setup install; want_code 2; want_out skills.list
}

case_list_without_final_newline() {
  printf 'caveman both\ntdd shared' > "${REPO}/skills.list"
  run_setup install; want_code 0
  want_link "${FAKE_HOME}/.agents/skills/tdd" "${REPO}/${SKILLS}/tdd"
}

case_folder_links_into_clone() {
  mkdir -p "${FAKE_HOME}/.claude"
  ln -s "${REPO}/${SKILLS}" "${FAKE_HOME}/.claude/skills"
  ln -s "${REPO}/docs" "${FAKE_HOME}/.agents"
  local before; before="$(snapshot "${REPO}")"
  run_setup install; want_code 1
  want_out "${FAKE_HOME}/.claude/skills"; want_out "${FAKE_HOME}/.agents"
  want_same "${before}" "$(snapshot "${REPO}")" repo
  run_setup uninstall
  want_same "${before}" "$(snapshot "${REPO}")" repo
}

case_folder_name_is_a_file() {
  echo mine > "${FAKE_HOME}/.agents"
  run_setup install; want_code 1; want_text "${FAKE_HOME}/.agents" mine
  want_link "${FAKE_HOME}/.claude/skills/caveman" "${REPO}/${SKILLS}/caveman"
}

case_status_warns() {
  run_setup install; run_setup status; want_code 0; want_no_out warning
  echo >> "${REPO}/${SKILLS}/tdd/SKILL.md"
  run_setup status; want_code 0; want_out uncommitted
  in_repo_git "${REPO}" checkout -q -- .
  echo >> "${REPO}/${RULES}"
  run_setup status; want_code 0; want_out uncommitted
  in_repo_git "${REPO}" checkout -q -- .
  in_repo_git "${REPO}" checkout -q -b try
  run_setup status; want_code 0; want_out "'try'"
}

case_bad_usage() {
  local args
  for args in '' 'instal' 'install extra'; do
    # shellcheck disable=SC2086
    run_setup ${args}; want_code 2
  done
  [[ -z "$(snapshot "${FAKE_HOME}")" ]] || fail "home changed"
}

case_skill_headers() {
  local f name
  for f in "${REPO}/${SKILLS}"/*/SKILL.md; do
    name="$(basename "$(dirname "${f}")")"
    [[ "$(sed -n 1p "${f}")" == "---" ]] || fail "${name}: no header"
    sed -n '2,/^---$/p' "${f}" | grep -qx "name: ${name}" || fail "${name}: name differs from folder"
    sed -n '2,/^---$/p' "${f}" | grep -q '^description:' || fail "${name}: no description"
    ! sed -n '2,/^---$/p' "${f}" | grep -q '^invocation:' || fail "${name}: has invocation key"
  done
}

# --- working rules ---------------------------------------------------------

case_policy_fresh() {
  run_setup install; want_code 0
  want_link "${FAKE_HOME}/.codex/AGENTS.override.md" "${REPO}/${RULES}"
  want_link "${FAKE_HOME}/.agents/AGENTS.md" "${REPO}/${RULES}"
  want_text "${FAKE_HOME}/.claude/CLAUDE.md" "@${REPO}/${RULES}"
  [[ ! -L "${FAKE_HOME}/.claude/CLAUDE.md" ]] || fail "CLAUDE.md is a link"
  want_out Cursor; want_out Trae
}

case_policy_conflicts() {
  mkdir -p "${FAKE_HOME}/.codex" "${FAKE_HOME}/.agents"
  echo mine > "${FAKE_HOME}/.codex/AGENTS.override.md"; echo mine > "${FAKE_HOME}/.agents/AGENTS.md"
  run_setup install; want_code 1
  want_text "${FAKE_HOME}/.codex/AGENTS.override.md" mine; want_text "${FAKE_HOME}/.agents/AGENTS.md" mine
  want_out "${FAKE_HOME}/.codex/AGENTS.override.md"; want_out "${FAKE_HOME}/.agents/AGENTS.md"
  want_link "${FAKE_HOME}/.agents/skills/tdd" "${REPO}/${SKILLS}/tdd"
}

case_claude_md_exists() {
  local f="${FAKE_HOME}/.claude/CLAUDE.md"
  mkdir -p "${FAKE_HOME}/.claude"; echo "see @${REPO}/${RULES} maybe" > "${f}"
  run_setup install; want_code 1; want_out "@${REPO}/${RULES}"
  want_text "${f}" "see @${REPO}/${RULES} maybe"
  echo "@${REPO}/${RULES}" >> "${f}"
  run_setup install; want_code 0
  run_setup status; want_code 0
}

case_claude_md_edited_after_install() {
  local f="${FAKE_HOME}/.claude/CLAUDE.md"
  run_setup install; echo "my note" >> "${f}"
  local before; before="$(cat "${f}")"
  run_setup uninstall; want_code 1; want_out "${f}"; want_text "${f}" "${before}"
}

case_claude_md_only_import() {
  run_setup install; echo >> "${FAKE_HOME}/.claude/CLAUDE.md"
  run_setup uninstall; want_code 0; want_gone "${FAKE_HOME}/.claude/CLAUDE.md"
}

case_claude_md_is_link() {
  local f="${FAKE_HOME}/.claude/CLAUDE.md"
  mkdir -p "${FAKE_HOME}/.claude"; echo mine > "${CASE_DIR}/real.md"; ln -s "${CASE_DIR}/real.md" "${f}"
  run_setup install; want_code 1; want_link "${f}" "${CASE_DIR}/real.md"; want_text "${CASE_DIR}/real.md" mine
  rm "${f}"; ln -s "${CASE_DIR}/absent.md" "${f}"
  run_setup install; want_code 1; want_link "${f}" "${CASE_DIR}/absent.md"; want_gone "${CASE_DIR}/absent.md"
  # A link to a file holding only the import is still the owner's.
  echo "@${REPO}/${RULES}" > "${CASE_DIR}/absent.md"
  run_setup install; want_code 0
  run_setup uninstall; want_link "${f}" "${CASE_DIR}/absent.md"; want_text "${CASE_DIR}/absent.md" "@${REPO}/${RULES}"
}

case_claude_md_moved_clone() {
  local f="${FAKE_HOME}/.claude/CLAUDE.md" new="${CASE_DIR}/new"
  run_setup install; mv "${REPO}" "${new}"
  run_from "${new}" status; want_code 1; want_out "${f}"
  run_from "${new}" install; want_code 0; want_text "${f}" "@${new}/${RULES}"
  printf 'my note\n@%s\n' "${REPO}/${RULES}" > "${f}"
  local before; before="$(cat "${f}")"
  run_from "${new}" install; want_code 1; want_out "@${new}/${RULES}"; want_text "${f}" "${before}"
}

case_rules_file_missing() {
  run_setup install; mv "${REPO}/policy" "${CASE_DIR}/policy-away"
  run_setup status; want_code 1
  want_no_out "ok ${FAKE_HOME}/.codex"; want_no_out "ok ${FAKE_HOME}/.claude/CLAUDE.md"
}

case_claude_md_extra_dead_import() {
  run_setup install; echo "@/gone/x/${RULES}" >> "${FAKE_HOME}/.claude/CLAUDE.md"
  run_setup status; want_code 1; want_out "@/gone/x/${RULES}"
}

case_claude_md_windows_line_endings() {
  local f="${FAKE_HOME}/.claude/CLAUDE.md"
  run_setup install; printf '@%s\r\n' "${REPO}/${RULES}" > "${f}"
  run_setup uninstall; want_code 1; want_out "${f}"; [[ -f "${f}" ]] || fail "file removed"
}

case_claude_md_read_only() {
  run_setup install; chmod 444 "${FAKE_HOME}/.claude/CLAUDE.md"
  run_setup uninstall; want_code 0; want_gone "${FAKE_HOME}/.claude/CLAUDE.md"
}

case_claude_md_other_clone() {
  run_setup install; cp -R "${REPO}" "${CASE_DIR}/second"
  run_from "${CASE_DIR}/second" install; want_code 1
  want_text "${FAKE_HOME}/.claude/CLAUDE.md" "@${REPO}/${RULES}"
}

case_path_with_space() {
  mv "${REPO}" "${CASE_DIR}/my repo"
  run_from "${CASE_DIR}/my repo" install; want_code 2; want_out space
  [[ -z "$(snapshot "${FAKE_HOME}")" ]] || fail "home changed"
}

case_codex_agents_md_warning() {
  run_setup install; echo "@/Users/me/.codex/RTK.md" > "${FAKE_HOME}/.codex/AGENTS.md"
  run_setup status; want_code 0; want_no_out ".codex/AGENTS.md"
  echo "a real rule" >> "${FAKE_HOME}/.codex/AGENTS.md"
  run_setup status; want_code 0; want_out ".codex/AGENTS.md"
  python3 -c 'print("another rule\n" * 60000)' >> "${FAKE_HOME}/.codex/AGENTS.md"
  run_setup status; want_code 0; want_out ".codex/AGENTS.md"
}

case_policy_size() {
  local n; n="$(wc -m < "${REPO}/${RULES}")"
  [[ "${n}" -gt 0 && "${n}" -lt 1200 ]] || fail "policy is ${n} characters"
}

# --- this repo's own docs ---------------------------------------------------

case_repo_docs() {
  local n; n="$(wc -m < "${REPO}/AGENTS.md")"
  [[ "${n}" -lt 1600 ]] || fail "AGENTS.md is ${n} characters"
  want_text "${REPO}/CLAUDE.md" "@AGENTS.md"
}

case_no_stale_references() {
  local old='attach\.sh|generate_[a-z_]*adapter|agent-skill-usage|agent-source|docs/ai/(incubator|loops)|bench/|inspect_attach'
  ! git -C "${REPO}" grep -nE "${old}" -- . ':!docs/superpowers' ':!docs/adr' ':!scripts/test.sh' >&2 || fail "old system still mentioned"
}

# --- run -------------------------------------------------------------------

make_template
if [[ $# -gt 0 ]]; then CASES="$*"; else CASES="$(declare -F | sed -n 's/^declare -f case_//p')"; fi

# Each case has its own folder, so four groups can run side by side.
run_group() {
  local n=0 c
  for c in ${CASES}; do
    n=$((n + 1))
    [[ $((n % 4)) -eq "$1" ]] || continue
    if (new_case "${c}"; "case_${c}") > "${TMP}/${c}.log" 2>&1; then echo pass > "${TMP}/${c}.result"; fi
  done
}
for g in 0 1 2 3; do run_group "${g}" & done
if [[ $# -eq 0 ]]; then
  if (cd "${SRC}" && python3 scripts/test_usage.py) > "${TMP}/usage.py.log" 2>&1; then echo pass > "${TMP}/usage.py.result"; fi
  CASES="${CASES} usage.py"
fi
wait

failed=0; passed=0
for c in ${CASES}; do
  if [[ -f "${TMP}/${c}.result" ]]; then passed=$((passed + 1))
  else echo "FAIL ${c}"; cat "${TMP}/${c}.log"; failed=$((failed + 1)); fi
done
if [[ "${failed}" -gt 0 ]]; then echo "FAILED: ${failed}, passed: ${passed}"; exit 1; fi
echo "OK (${passed} checks)"
