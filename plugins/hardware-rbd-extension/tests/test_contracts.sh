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

test_hw_doc_skill() {
  # @req: FUNC-DOC-001
  # Given the plugin, when the document references are searched, then hw-doc owns them and the others point to it
  check_cases <<'CASES'
FUNC-DOC-001|skills/hw-doc/SKILL.md|^--- name: hw-doc
FUNC-DOC-001|skills/hw-doc/SKILL.md|without a hardware change
FUNC-DOC-001|skills/hw-doc/SKILL.md|patterns\.md
FUNC-DOC-001|skills/hw-doc/SKILL.md|multiwire\.md
FUNC-DOC-001|skills/hw-doc/SKILL.md|ships no generator
FUNC-DOC-001|skills/hw-doc/SKILL.md|[Cc]opy and adapt
FUNC-DOC-001|skills/hw-doc/patterns.md|Generated hardware docs
FUNC-DOC-001|skills/hw-change/SKILL.md|hw-doc/patterns\.md
FUNC-DOC-001|skills/hw-change/SKILL.md|hw-doc/multiwire\.md
FUNC-DOC-001|agents/doc-reviewer.md|hw-doc/multiwire\.md
FUNC-DOC-001|README.md|hw-doc
CASES
  # Given the move, when hw-change is listed, then its old copy of patterns.md is gone
  if [ -e skills/hw-change/patterns.md ]; then
    FAIL=$((FAIL + 1)); echo "  FAIL: FUNC-DOC-001 — skills/hw-change/patterns.md still exists"
  else PASS=$((PASS + 1)); fi
}

test_multiwire_rules() {
  # @req: FUNC-DOC-002
  # Given the multi-wire rules, when searched for each rule, then each is stated
  check_cases <<'CASES'
FUNC-DOC-002|skills/hw-doc/multiwire.md|connection point to the next
FUNC-DOC-002|skills/hw-doc/multiwire.md|changes folio keeps its number
FUNC-DOC-002|skills/hw-doc/multiwire.md|drawn black
FUNC-DOC-002|skills/hw-doc/multiwire.md|ring of the wire's colour at each end
FUNC-DOC-002|skills/hw-doc/multiwire.md|no common bar
FUNC-DOC-002|skills/hw-doc/multiwire.md|filled disc[^.]*JST male
FUNC-DOC-002|skills/hw-doc/multiwire.md|circle[^.]*JST female
FUNC-DOC-002|skills/hw-doc/multiwire.md|filled square[^.]*Dupont male
FUNC-DOC-002|skills/hw-doc/multiwire.md|hollow square[^.]*Dupont female
FUNC-DOC-002|skills/hw-doc/multiwire.md|filled triangle[^.]*soldered
FUNC-DOC-002|skills/hw-doc/multiwire.md|A4 landscape
FUNC-DOC-002|skills/hw-doc/multiwire.md|10 numbered columns
FUNC-DOC-002|skills/hw-doc/multiwire.md|`n → f\.c`
FUNC-DOC-002|skills/hw-doc/multiwire.md|length table[^.]*own folio
FUNC-DOC-002|skills/hw-doc/multiwire.md|one vertical
FUNC-DOC-002|skills/hw-doc/multiwire.md|end to end
FUNC-DOC-002|skills/hw-doc/multiwire.md|2\.5 mm
FUNC-DOC-002|skills/hw-doc/multiwire.md|under a cross-reference label
FUNC-DOC-002|skills/hw-doc/multiwire.md|as wide as its name
FUNC-DOC-002|skills/hw-doc/multiwire.md|refuses to output
FUNC-DOC-002|skills/hw-doc/multiwire.md|two adjacent blocks
FUNC-DOC-002|skills/hw-doc/multiwire.md|not a folio boundary
FUNC-DOC-002|skills/hw-doc/multiwire.md|module's own header[^.]*still drawn
FUNC-DOC-002|skills/hw-doc/multiwire.md|both halves, adjacent in one row
FUNC-DOC-002|skills/hw-doc/multiwire.md|halves against the connector list
FUNC-DOC-002|skills/hw-review/checklist.md|[Mm]ulti-wire diagram
CASES
}

test_wire_numbers() {
  # @req: FUNC-DOC-003
  # Given the document patterns, when searched for the numbering rule, then numbers are frozen identifiers
  check_cases <<'CASES'
FUNC-DOC-003|skills/hw-doc/patterns.md|identifies a wire[^.]*not a rank
FUNC-DOC-003|skills/hw-doc/patterns.md|build order[^.]*otherwise[^.]*diagram order
FUNC-DOC-003|skills/hw-doc/patterns.md|never reused
FUNC-DOC-003|skills/hw-doc/patterns.md|next free number
FUNC-DOC-003|skills/hw-doc/patterns.md|[Gg]aps are allowed
FUNC-DOC-003|skills/hw-doc/patterns.md|`w1`, `w12`
FUNC-DOC-003|skills/hw-doc/patterns.md|bare on the diagram
FUNC-DOC-003|skills/hw-doc/patterns.md|duplicate number
FUNC-DOC-003|skills/hw-doc/multiwire.md|patterns\.md
FUNC-DOC-003|skills/hw-review/checklist.md|never reused
CASES
}

test_wire_joints() {
  # @req: FUNC-DOC-004
  # Given several wire ends on one point, when the rules are searched, then the joint follows the end point type
  check_cases <<'CASES'
FUNC-DOC-004|skills/hw-doc/patterns.md|module pad[^.]*splice[^.]*1 cm before the pad
FUNC-DOC-004|skills/hw-doc/patterns.md|hole of a hand-wired board[^.]*solder[^.]*together in the hole
FUNC-DOC-004|skills/hw-doc/patterns.md|crimp contact[^.]*crimp[^.]*together
FUNC-DOC-004|skills/hw-doc/patterns.md|derives[^.]*from the wire list
FUNC-DOC-004|skills/hw-doc/patterns.md|no list of junctions[^.]*by hand
FUNC-DOC-004|skills/hw-doc/multiwire.md|`· splice`[^.]*legend
FUNC-DOC-004|skills/hw-review/checklist.md|more than one wire end[^.]*consistent joint
CASES
}

test_printing_rules
test_printability_check
test_slicer_projects
test_print_feedback
test_review_and_preflight
test_hw_doc_skill
test_multiwire_rules
test_wire_numbers
test_wire_joints
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
