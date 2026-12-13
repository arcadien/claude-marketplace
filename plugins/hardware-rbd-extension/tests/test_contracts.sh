#!/usr/bin/env bash
# Text contracts: the skills, the agent and the checklists state the rules of the requirements.
# Files are searched as one line, so wrapping does not matter.
cd "$(dirname "$0")/.." || exit 1
PASS=0
FAIL=0

# check_cases: lines of "ID|file|extended regex" on stdin
check_cases() {
  local id file regex
  while IFS='|' read -r id file regex; do
    if tr -s '\r\n ' ' ' < "$file" 2>/dev/null | grep -qE -- "${regex//¦/|}"; then
      PASS=$((PASS + 1))
    else
      FAIL=$((FAIL + 1)); echo "  FAIL: $id — $file does not state /$regex/"
    fi
  done
}

test_printing_rules() {
  # @req: FUNC-PRT-001
  # Given the printing rules, when searched for each subject, then each has its rule and default limit
  check_cases <<'CASES'
FUNC-PRT-001|skills/hw-change/printing.md|never .mirror\(\)
FUNC-PRT-001|skills/hw-change/printing.md|[Cc]ompare .* assembly
FUNC-PRT-001|skills/hw-change/printing.md|bounding box .* bed
FUNC-PRT-001|skills/hw-change/printing.md|45°
FUNC-PRT-001|skills/hw-change/printing.md|3 layers
FUNC-PRT-001|skills/hw-change/printing.md|2 line widths
FUNC-PRT-001|skills/hw-change/printing.md|2 mm
FUNC-PRT-001|skills/hw-change/printing.md|bed face .*1\.5 mm.*to calibrate
FUNC-PRT-001|skills/hw-change/printing.md|vertical face
FUNC-PRT-001|skills/hw-change/printing.md|[Cc]learances .* layer height
FUNC-PRT-001|skills/hw-change/printing.md|soldered
FUNC-PRT-001|skills/hw-change/printing.md|project.* win
FUNC-PRT-001|skills/hw-change/SKILL.md|printing\.md
CASES
}

test_printability_check() {
  # @req: FUNC-PRT-002
  # Given the workflow and the reviewer, when a printed part changes, then the slicer check precedes the commit
  check_cases <<'CASES'
FUNC-PRT-002|skills/hw-change/SKILL.md|met, not met or not checked
FUNC-PRT-002|skills/hw-change/SKILL.md|[Bb]efore committing a printed part.*slice.*first layer, supports, bridges.*[Ww]ait for
FUNC-PRT-002|skills/hw-change/SKILL.md|[Aa]sk again if the part changes after this check
FUNC-PRT-002|skills/hw-change/printing.md|assert
FUNC-PRT-002|skills/hw-change/printing.md|[Nn]ever (declare¦call) a part printable
FUNC-PRT-002|agents/doc-reviewer.md|[Nn]ever declare a part printable
CASES
}

test_slicer_projects() {
  # @req: FUNC-PRT-003
  # Given a slicer project, when meshes change, then only the meshes are refreshed
  check_cases <<'CASES'
FUNC-PRT-003|skills/hw-change/SKILL.md|slicer project.*never regenerate or rearrange
FUNC-PRT-003|skills/hw-change/SKILL.md|close it in the slicer.*reopen it
FUNC-PRT-003|skills/hw-change/SKILL.md|parts to reload
CASES
}

test_print_feedback() {
  # @req: FUNC-PRT-004
  # Given a print or bench result, when the user reports it, then values and observations are recorded
  check_cases <<'CASES'
FUNC-PRT-004|skills/hw-change/SKILL.md|measurements document.*filament.*print settings
FUNC-PRT-004|skills/hw-change/SKILL.md|docs/feedback\.md
FUNC-PRT-004|skills/hw-change/SKILL.md|contradicts a requirement.*before the model
CASES
}

test_review_and_preflight() {
  # @req: FUNC-REV-004
  # @req: FUNC-CHG-002
  # Given the checklist and the preflight, when searched, then both state the rule
  check_cases <<'CASES'
FUNC-REV-004|skills/hw-review/checklist.md|build step number cited in a bench sheet.*exists
FUNC-CHG-002|skills/hw-change/SKILL.md|dirty with unrelated work, stop and offer .*git worktree
CASES
}

test_printing_rules
test_printability_check
test_slicer_projects
test_print_feedback
test_review_and_preflight
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
