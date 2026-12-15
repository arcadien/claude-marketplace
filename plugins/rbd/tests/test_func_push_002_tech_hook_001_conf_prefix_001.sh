#!/usr/bin/env bash
# Integration tests for FUNC-PUSH-001, FUNC-PUSH-002, TECH-HOOK-001, TECH-HOOK-002, CONF-PREFIX-001, CONF-DRAFT-001
# Requirements:
#   FUNC-PUSH-001  — open findings in the newest audit report of each kind (by file name) block the push
#   FUNC-PUSH-002  — only commits not yet on the remote tracking branch are checked
#                    (a blocked command that commits first is told to push in its own call)
#                    (base branch when there is no upstream)
#   TECH-HOOK-001  — `git push` is detected wherever it runs in the command line,
#                    and not when it is only text (echo argument)
#   TECH-HOOK-002  — the repository being pushed is checked, only when it holds an RBD project
#   CONF-PREFIX-001 — `extra_commit_prefixes` in .rbd/config.yml are accepted
#   CONF-DRAFT-001  — prefixes in `draft_ok_prefixes` may cite draft requirements
#   TECH-FMT-001    — plat(ID) implements a PLAT requirement
#   UI-DOC-003      — the status is found with a blank line between fields
#
# Each case builds a throwaway repository with a bare remote and runs the real
# hook script on a PreToolUse JSON payload. Exit code 0 = allowed, 2 = blocked.

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HOOK="$REPO_ROOT/hooks/rbd-pre-push-check.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
PUSH_CMD="git push origin HEAD"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# new_repo <name> [rbd_dir]: bare remote + clone with one pushed commit on main; prints the clone path.
# The RBD project (.rbd/config.yml) sits in rbd_dir, relative to the root (default: root; "none": no RBD).
new_repo() {
  local d="$WORK/$1" rbd="${2:-.}"
  git init -q --bare "$d.git"
  git init -q -b main "$d"
  (
    cd "$d" || exit 1
    git config user.email t@t && git config user.name t
    git remote add origin "$d.git"
    if [ "$rbd" != none ]; then
      mkdir -p "$rbd/.rbd" && printf 'linter:\n  command: "true"\n' > "$rbd/.rbd/config.yml"
      git add . && git commit -q -m "plan: init rbd project"
    else
      git commit -q --allow-empty -m "init"
    fi
    git push -q -u origin main
  )
  printf '%s' "$d"
}

commit() { git -C "$1" commit -q --allow-empty -m "$2"; }

# run_hook <session_dir> <command>: runs the hook from the session directory (process cwd and
# payload cwd), prints the hook exit code
run_hook() {
  local payload
  payload=$(printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$(printf '%s' "$2" | sed 's/"/\\"/g')")
  (cd "$1" && printf '%s' "$payload" | bash "$HOOK" >/dev/null 2>&1)
  printf '%s' "$?"
}

# hook_stderr <session_dir> <command>: prints what the hook writes to stderr
hook_stderr() {
  local payload
  payload=$(printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2")
  (cd "$1" && printf '%s' "$payload" | bash "$HOOK" 2>&1 >/dev/null)
}

assert_contains() {
  local description="$1" needle="$2" haystack="$3"
  case "$haystack" in
    *"$needle"*) echo "  PASS: $description"; PASS=$((PASS + 1)) ;;
    *) echo "  FAIL: $description (no '$needle' in '$haystack')"; FAIL=$((FAIL + 1)) ;;
  esac
}

assert_rc() {
  local description="$1" expected="$2" actual="$3"
  if [ "$actual" = "$expected" ]; then
    echo "  PASS: $description"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $description (expected exit $expected, got $actual)"
    FAIL=$((FAIL + 1))
  fi
}

# ---------------------------------------------------------------------------
# CONF-PREFIX-001: project-specific extra commit prefixes
# ---------------------------------------------------------------------------

test_extra_prefix_rejected_without_config() {
  echo "test_extra_prefix_rejected_without_config"
  # @req: CONF-PREFIX-001
  # Given a repository without extra_commit_prefixes and an unpushed hw: commit
  local r; r=$(new_repo no_cfg)
  git -C "$r" switch -q -c work
  commit "$r" "hw: change the enclosure"
  # When the hook sees a push
  # Then the push is blocked: hw is not a built-in prefix
  assert_rc "hw: blocked when not declared" 2 "$(run_hook "$r" "$PUSH_CMD")"
}

test_extra_prefix_accepted_from_config() {
  echo "test_extra_prefix_accepted_from_config"
  # @req: CONF-PREFIX-001
  # Given .rbd/config.yml declares extra_commit_prefixes: [hw, cad]
  local r; r=$(new_repo cfg)
  mkdir -p "$r/.rbd" && printf 'linter:\n  command: "true"\nextra_commit_prefixes: [hw, cad]\n' > "$r/.rbd/config.yml"
  git -C "$r" switch -q -c work
  commit "$r" "hw: change the enclosure"
  commit "$r" "cad(case): new lid"
  # When the hook sees a push
  # Then both extra prefixes are accepted, and a wrong prefix is still blocked
  assert_rc "hw: and cad(...): allowed when declared" 0 "$(run_hook "$r" "$PUSH_CMD")"
  commit "$r" "wip: something"
  assert_rc "undeclared prefix still blocked" 2 "$(run_hook "$r" "$PUSH_CMD")"
}

# ---------------------------------------------------------------------------
# FUNC-PUSH-002: only commits about to be pushed are checked
# ---------------------------------------------------------------------------

test_pushed_commits_not_rechecked() {
  echo "test_pushed_commits_not_rechecked"
  # @req: FUNC-PUSH-002
  # Given a bad commit already on the remote tracking branch, and a good new one
  local r; r=$(new_repo pushed)
  git -C "$r" switch -q -c work
  commit "$r" "wip: published before the gate"
  git -C "$r" push -q -u origin work
  commit "$r" "docs: new change"
  # When the hook sees a push
  # Then only the new commit is checked: the push is allowed
  assert_rc "published bad commit ignored" 0 "$(run_hook "$r" "$PUSH_CMD")"
}

test_requirement_ids_checked() {
  echo "test_requirement_ids_checked"
  # @req: FUNC-PUSH-002
  # @req: TECH-FMT-001
  # @req: UI-DOC-003
  # Given requirements FUNC-A-001, FUNC-A-002 and TECH-B-001 validated, FUNC-C-001 still draft, FUNC-D-001 deprecated,
  # and PLAT-E-001 validated, written with a blank line between fields
  local r; r=$(new_repo ids)
  mkdir -p "$r/requirements"
  printf '%s\n' '### FUNC-A-001' '**Status:** validated  ' '' '### FUNC-A-002' '**Status:** validated  ' '' '### FUNC-C-001' '**Status:** draft  ' '' '### FUNC-D-001' '**Status:** deprecated  ' > "$r/requirements/functional.md"
  printf '%s\n' '### TECH-B-001' '**Title:** t  ' '**Status:** validated  ' > "$r/requirements/technical.md"
  printf '%s\n' '### PLAT-E-001' '' '**Title:** t' '' '**Status:** validated' '' '**Description:** d' > "$r/requirements/platform.md"
  git -C "$r" add . && git -C "$r" commit -q -m "plan: requirements" && git -C "$r" push -q origin main
  git -C "$r" switch -q -c work
  # When a branch carries one commit with this message
  # Then the hook exits with the expected code
  local expected msg
  while IFS='|' read -r expected msg; do
    git -C "$r" reset -q --hard main
    commit "$r" "$msg"
    assert_rc "$msg" "$expected" "$(run_hook "$r" "$PUSH_CMD")"
  done <<'CASES'
0|feat(FUNC-A-001): validated FUNC id
0|feat(TECH-B-001): validated TECH id
0|test(FUNC-A-001,TECH-B-001): two validated ids
2|feat(TECH-ZZZ-999): unknown TECH id
2|feat(FUNC-A-001,TECH-ZZZ-999): unknown second id
0|feat(FUNC-A-001..002): range of validated ids
2|feat(FUNC-A-001..003): range reaching an unknown id
2|feat(TECH-B-001,FUNC-A-002..003): range after another id
2|feat(FUNC-C-001): id not validated
0|test(FUNC-D-001): remove tests of a deprecated requirement
2|test(FUNC-C-001): draft id without draft_ok_prefixes
2|feat(foo): no id in scope
2|feat: no id at all
0|req(FUNC-NEW-001): new requirement, not looked up
2|req: no id
0|fix: no id needed
0|plat(PLAT-E-001): validated PLAT id, fields separated by blank lines
2|plat: no id
CASES
  # When a feat commit cites the draft FUNC-C-001
  # Then the message tells to revalidate it with a req commit
  git -C "$r" reset -q --hard main
  commit "$r" "feat(FUNC-C-001): code of a draft requirement"
  assert_contains "draft id: revalidate hint" "revalidate FUNC-C-001 with a req(FUNC-C-001): commit" "$(hook_stderr "$r" "$PUSH_CMD")"
}

test_draft_ok_prefixes() {
  echo "test_draft_ok_prefixes"
  # @req: CONF-DRAFT-001
  # Given FUNC-A-001 validated, FUNC-C-001 draft, and draft_ok_prefixes: [test]
  local r; r=$(new_repo draftok)
  mkdir -p "$r/requirements"
  printf '%s
' '### FUNC-A-001' '**Status:** validated  ' '' '### FUNC-C-001' '**Status:** draft  ' > "$r/requirements/functional.md"
  printf 'linter:
  command: "true"
draft_ok_prefixes: [test]
' > "$r/.rbd/config.yml"
  git -C "$r" add . && git -C "$r" commit -q -m "plan: requirements" && git -C "$r" push -q origin main
  git -C "$r" switch -q -c work
  # When a branch carries one commit with this message
  # Then the hook exits with the expected code
  local expected msg
  while IFS='|' read -r expected msg; do
    git -C "$r" reset -q --hard main
    commit "$r" "$msg"
    assert_rc "$msg" "$expected" "$(run_hook "$r" "$PUSH_CMD")"
  done <<'CASES'
0|test(FUNC-C-001): bench sheet of a draft requirement
0|test(FUNC-A-001,FUNC-C-001): validated and draft ids
2|feat(FUNC-C-001): feat still needs a validated requirement
2|test(FUNC-ZZZ-999): unknown id still blocked
2|test: no id still blocked
CASES
}

test_latest_audit_chosen_by_name() {
  echo "test_latest_audit_chosen_by_name"
  # @req: FUNC-PUSH-001
  # Given audits/ holding these reports, written in this order (every mtime set to 2026-01-01)
  # When the hook sees a push after each report is added
  # Then only the latest audit report by name counts; review reports are ignored
  local r; r=$(new_repo audit)
  mkdir -p "$r/audits"
  git -C "$r" switch -q -c work
  commit "$r" "docs: change"
  local name status rc label
  while IFS='|' read -r name status rc label; do
    printf '| F | x | **Status:** %s |\n' "$status" > "$r/audits/$name"
    touch -d '2026-01-01' "$r/audits/$name"
    assert_rc "$label" "$rc" "$(run_hook "$r" "$PUSH_CMD")"
  done <<'CASES'
2026-02-01-audit.md|fixed|0|clean audit allows
2026-01-01-audit.md|open|0|older open audit ignored, even written last
2026-03-01-audit.md|open|2|latest open audit blocks
2026-03-01-audit-2.md|fixed|0|same-day -audit-2 comes after -audit
2026-03-01-audit-10.md|open|2|same-day -audit-10 comes after -audit-2
2026-03-02-audit.md|fixed|0|next day clean audit allows
2026-03-02-review-work.md|open|0|review report is not an audit report
CASES
}

test_newest_audit_of_each_kind_checked() {
  echo "test_newest_audit_of_each_kind_checked"
  # @req: FUNC-PUSH-001
  # Given audits/ holding /rbd-audit and code-quality reports, written in this order
  # When the hook sees a push after each report is added
  # Then the newest report of each kind counts, and a blocking message names the open report
  local r; r=$(new_repo kinds)
  mkdir -p "$r/audits"
  git -C "$r" switch -q -c work
  commit "$r" "docs: change"
  local name status rc label
  while IFS='|' read -r name status rc label; do
    printf '| F | x | **Status:** %s |\n' "$status" > "$r/audits/$name"
    assert_rc "$label" "$rc" "$(run_hook "$r" "$PUSH_CMD")"
    [ "$rc" = 2 ] && assert_contains "$label: message names it" "$name" "$(hook_stderr "$r" "$PUSH_CMD")"
  done <<'CASES'
2026-12-12-audit.md|fixed|0|clean rbd report allows
2026-12-12-code-quality-audit.md|open: reason|2|open code-quality report blocks beside a clean rbd report
2026-12-13-code-quality-audit.md|fixed|0|newer clean code-quality report supersedes the older open one
2026-12-13-audit.md|open|2|open rbd report blocks though a clean code-quality report sorts after it
2026-12-13-audit-2.md|fixed|0|same-day -audit-2 supersedes the open rbd report
2026-12-13-code-quality-audit-2.md|open|2|same-day -code-quality-audit-2 comes after -code-quality-audit
CASES
  # Given the open code-quality report is listed in audits/exclusions.yml
  printf 'exclusions:\n  - id: X-001\n    finding: "2026-12-13-code-quality-audit-2.md"\n' > "$r/audits/exclusions.yml"
  # Then the push is allowed
  assert_rc "excluded open code-quality report allows" 0 "$(run_hook "$r" "$PUSH_CMD")"
}

test_merge_commits_not_checked() {
  echo "test_merge_commits_not_checked"
  # @req: FUNC-PUSH-002
  # Given a work branch that merged main after main moved on
  local r; r=$(new_repo merge)
  git -C "$r" switch -q -c work
  commit "$r" "docs: on work"
  git -C "$r" switch -q main
  commit "$r" "docs: on main"
  git -C "$r" switch -q work
  git -C "$r" merge -q --no-edit main
  # When the hook sees a push
  # Then the "Merge branch ..." commit is not checked: the push is allowed
  assert_rc "merge commit allowed" 0 "$(run_hook "$r" "$PUSH_CMD")"
}

test_branch_without_upstream_checked_against_base() {
  echo "test_branch_without_upstream_checked_against_base"
  # @req: FUNC-PUSH-002
  # Given a new local branch with no upstream and a bad commit
  local r; r=$(new_repo no_upstream)
  git -C "$r" switch -q -c work
  commit "$r" "wip: never pushed"
  # When the hook sees a push
  # Then commits since the base branch are checked: the push is blocked
  assert_rc "bad commit on a new branch blocked" 2 "$(run_hook "$r" "$PUSH_CMD")"
}

# ---------------------------------------------------------------------------
# TECH-HOOK-001: git push detection
# ---------------------------------------------------------------------------

test_push_detected_after_other_commands() {
  echo "test_push_detected_after_other_commands"
  # @req: TECH-HOOK-001
  # Given an unpushed bad commit
  local r; r=$(new_repo detect)
  git -C "$r" switch -q -c work
  commit "$r" "wip: bad"
  # When git push runs after cd &&, after ;, or as git -C <dir> push
  # Then the hook intercepts each of them
  assert_rc "cd dir && git push" 2 "$(run_hook "$r" "cd $r && $PUSH_CMD")"
  assert_rc "git status; git push" 2 "$(run_hook "$r" "git status; $PUSH_CMD")"
  assert_rc "git -C dir push" 2 "$(run_hook "$r" "git -C $r push origin HEAD")"
}

test_hook_runs_from_plugin() {
  echo "test_hook_runs_from_plugin"
  # @req: TECH-HOOK-001
  # Given the plugin's hook registration and init instructions
  # When they are read
  # Then the hook runs from the plugin directory, and init copies nothing to ~/.claude/hooks
  assert_contains "hooks.json uses CLAUDE_PLUGIN_ROOT" '${CLAUDE_PLUGIN_ROOT}/hooks/rbd-pre-push-check.sh' "$(cat "$REPO_ROOT/hooks/hooks.json")"
  if grep -q "claude/hooks" "$REPO_ROOT/skills/rbd/SKILL.md"; then
    echo "  FAIL: init still installs a copy in ~/.claude/hooks"; FAIL=$((FAIL + 1))
  else
    echo "  PASS: init installs no copy"; PASS=$((PASS + 1))
  fi
}

test_block_reason_on_stderr() {
  echo "test_block_reason_on_stderr"
  # @req: TECH-HOOK-001
  # Given an unpushed commit with a bad prefix and quotes in its message
  local r; r=$(new_repo reason)
  git -C "$r" switch -q -c work
  commit "$r" 'wip: the "quoted" change'
  # When the hook blocks the push
  # Then the reason, naming the commit, is on stderr
  assert_contains "stderr names the bad commit" 'wip: the "quoted" change' "$(hook_stderr "$r" "$PUSH_CMD")"
}

test_push_text_not_detected() {
  echo "test_push_text_not_detected"
  # @req: TECH-HOOK-001
  # Given an unpushed bad commit
  local r; r=$(new_repo text)
  git -C "$r" switch -q -c work
  commit "$r" "wip: bad"
  # When the words only appear as text in another command
  # Then the hook lets it run
  assert_rc "echo \"git push\" not intercepted" 0 "$(run_hook "$r" "echo \"$PUSH_CMD later\"")"
  assert_rc "git status not intercepted" 0 "$(run_hook "$r" "git status")"
}

# ---------------------------------------------------------------------------
# TECH-HOOK-002: the repository being pushed is the one checked
# ---------------------------------------------------------------------------

test_target_repo_checked_not_session_repo() {
  echo "test_target_repo_checked_not_session_repo"
  # @req: TECH-HOOK-002
  # Given a session started in repo A, and another repo B
  local a b; a=$(new_repo session_a); b=$(new_repo target_b)
  git -C "$a" switch -q -c work; git -C "$b" switch -q -c work
  commit "$b" "wip: bad commit in B"
  # When the push goes to B through cd, a relative cd, or git -C
  # Then B's bad commit blocks it
  assert_rc "cd B && git push blocked by B" 2 "$(run_hook "$a" "cd $b && $PUSH_CMD")"
  assert_rc "cd ../B && git push blocked by B" 2 "$(run_hook "$a" "cd ../target_b && $PUSH_CMD")"
  assert_rc "git -C B push blocked by B" 2 "$(run_hook "$a" "git -C $b push origin HEAD")"
  # Given now the bad commit is only in A, and B is clean
  git -C "$b" reset -q --hard main
  commit "$a" "wip: bad commit in A"
  # Then pushing B is allowed, pushing from A still blocked
  assert_rc "cd B && git push ignores A" 0 "$(run_hook "$a" "cd $b && $PUSH_CMD")"
  assert_rc "plain git push checks A" 2 "$(run_hook "$a" "$PUSH_CMD")"
}

test_non_rbd_repo_not_checked() {
  echo "test_non_rbd_repo_not_checked"
  # @req: TECH-HOOK-002
  # Given a repository without .rbd/config.yml and a bad commit
  local r; r=$(new_repo plain none)
  git -C "$r" switch -q -c work
  commit "$r" "wip: not an rbd project"
  # When the hook sees a push
  # Then it lets it through
  assert_rc "non-RBD repo allowed" 0 "$(run_hook "$r" "$PUSH_CMD")"
  # And a directory outside any git repository is allowed too
  mkdir -p "$WORK/no_git"
  assert_rc "outside git allowed" 0 "$(run_hook "$WORK/no_git" "$PUSH_CMD")"
}

test_rbd_project_in_subdirectory() {
  echo "test_rbd_project_in_subdirectory"
  # @req: TECH-HOOK-002
  # Given a monorepo whose RBD project lives in plugins/p, declaring extra prefix hw
  local r; r=$(new_repo mono plugins/p)
  printf 'linter:\n  command: "true"\nextra_commit_prefixes: [hw]\n' > "$r/plugins/p/.rbd/config.yml"
  git -C "$r" switch -q -c work
  commit "$r" "hw: from the subproject config"
  # When the hook sees a push
  # Then the subproject config applies
  assert_rc "subproject extra prefix allowed" 0 "$(run_hook "$r" "$PUSH_CMD")"
  commit "$r" "wip: bad"
  assert_rc "bad commit in monorepo blocked" 2 "$(run_hook "$r" "$PUSH_CMD")"
}

test_several_rbd_projects_in_repository() {
  echo "test_several_rbd_projects_in_repository"
  # @req: TECH-HOOK-002
  # Given a monorepo with RBD projects plugins/a (FUNC-A-001, extra prefix hw) and plugins/b (FUNC-B-001)
  local r; r=$(new_repo multi plugins/a)
  mkdir -p "$r/plugins/a/requirements" "$r/plugins/b/.rbd" "$r/plugins/b/requirements" "$r/plugins/a/audits"
  printf 'linter:
  command: "true"
extra_commit_prefixes: [hw]
' > "$r/plugins/a/.rbd/config.yml"
  printf 'linter:
  command: "true"
' > "$r/plugins/b/.rbd/config.yml"
  printf '%s
' '### FUNC-A-001' '**Status:** validated' > "$r/plugins/a/requirements/functional.md"
  printf '%s
' '### FUNC-B-001' '**Status:** validated' > "$r/plugins/b/requirements/functional.md"
  git -C "$r" add . && git -C "$r" commit -q -m "plan: two projects" && git -C "$r" push -q origin main
  git -C "$r" switch -q -c work
  # When a branch carries one commit with this message, changing this file
  # Then the commit is checked against the projects it changes, or all of them when it changes none
  local expected file msg
  while IFS='|' read -r expected file msg; do
    git -C "$r" reset -q --hard main
    echo x >> "$r/$file" && git -C "$r" add "$file" && git -C "$r" commit -q -m "$msg"
    assert_rc "$msg ($file)" "$expected" "$(run_hook "$r" "$PUSH_CMD")"
  done <<'CASES'
0|plugins/b/x.md|feat(FUNC-B-001): id of the second project, change in it
2|plugins/b/x.md|feat(FUNC-A-001): id of another project
0|README.md|feat(FUNC-B-001): change outside every project, id of one of them
2|README.md|feat(FUNC-Z-001): change outside every project, unknown id
2|plugins/b/x.md|hw: prefix declared by another project only
0|plugins/a/x.md|hw: prefix declared by the changed project
CASES
  # Given an open audit finding in plugins/a only
  printf '| F | x | **Status:** open |
' > "$r/plugins/a/audits/2026-01-01-audit.md"
  # Then a commit changing plugins/b is allowed, one changing plugins/a is blocked
  git -C "$r" reset -q --hard main
  echo x >> "$r/plugins/b/x.md" && git -C "$r" add plugins/b/x.md && git -C "$r" commit -q -m "feat(FUNC-B-001): b"
  assert_rc "open audit of another project ignored" 0 "$(run_hook "$r" "$PUSH_CMD")"
  echo x >> "$r/plugins/a/x.md" && git -C "$r" add plugins/a/x.md && git -C "$r" commit -q -m "feat(FUNC-A-001): a"
  assert_rc "open audit of the changed project blocks" 2 "$(run_hook "$r" "$PUSH_CMD")"
}

test_block_hint_for_commit_before_push() {
  echo "test_block_hint_for_commit_before_push"
  # @req: FUNC-PUSH-002
  # Given an unpushed commit with a bad prefix
  local r; r=$(new_repo amend)
  git -C "$r" switch -q -c work
  commit "$r" "wip: bad prefix"
  # When the hook blocks a command that pushes, alone or after a commit
  # Then the message tells to push in its own call only when the command commits first
  local cmd hint out
  while IFS='|' read -r hint cmd; do
    out=$(hook_stderr "$r" "$cmd")
    case "$out" in *"run git push in its own call"*) out=yes ;; *) out=no ;; esac
    assert_rc "hint $hint for: $cmd" "$hint" "$out"
  done <<'CASES'
no|git push origin HEAD
yes|git commit --amend -m 'feat(FUNC-A-001): x' && git push origin HEAD
yes|git -C . commit -m x; git push
CASES
}

test_target_repo_checked_not_session_repo
test_non_rbd_repo_not_checked
test_several_rbd_projects_in_repository
test_rbd_project_in_subdirectory
test_extra_prefix_rejected_without_config
test_extra_prefix_accepted_from_config
test_pushed_commits_not_rechecked
test_branch_without_upstream_checked_against_base
test_merge_commits_not_checked
test_latest_audit_chosen_by_name
test_newest_audit_of_each_kind_checked
test_requirement_ids_checked
test_draft_ok_prefixes
test_push_detected_after_other_commands
test_push_text_not_detected
test_block_reason_on_stderr
test_block_hint_for_commit_before_push
test_hook_runs_from_plugin

echo
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
