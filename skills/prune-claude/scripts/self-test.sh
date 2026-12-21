#!/bin/bash
# self-test.sh - verify check-stale.sh against two throwaway fixture projects.
#
# Fixtures live in a temp folder that is removed on exit. Nothing is written to
# ~/.claude: the memory fixture is passed to the checker with --memory-dir.
#
# Usage: bash self-test.sh
# Output: PASS/FAIL lines on stdout; exit 1 if any check fails.
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
CHECK="$HERE/check-stale.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FAILED=0

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }
expect() { # name, output, pattern
  if printf '%s\n' "$2" | grep -qE "$3"; then pass "$1"; else fail "$1"; fi
}
expect_not() {
  if printf '%s\n' "$2" | grep -qE "$3"; then fail "$1"; else pass "$1"; fi
}

# --- Fixture A: bloated CLAUDE.md -------------------------------------------
A="$TMP/project-a"; mkdir -p "$A/src"
cat > "$A/package.json" <<'EOF'
{
  "name": "fixture-a",
  "scripts": {
    "build": "echo build",
    "test": "echo test"
  }
}
EOF
echo "x" > "$A/src/index.js"
cat > "$A/AGENTS.md" <<'EOF'
# Agents
- Always run the full test suite before committing any change.
EOF
{
  echo "# Project"
  echo "- NEVER run \`rm -rf\` or drop database tables without asking the user first."
  echo "- Always run the full test suite before committing any change."
  echo "- Run \`npm run lint:fix\` before committing."
  echo "- Build with \`npm run build\`; entry point is \`src/index.js\`."
  echo "- The legacy importer lives in \`src/legacy/importer.js\`."
  i=1; while [ $i -le 210 ]; do echo "- Filler note number $i about nothing in particular here."; i=$((i+1)); done
} > "$A/CLAUDE.md"

OUT_A=$(bash "$CHECK" --project "$A" --memory-dir "$TMP/none" 2>/dev/null)
expect "A: dead npm script found"          "$OUT_A" $'MISSING_SCRIPT\tCLAUDE.md\t[0-9]+\tnpm run lint:fix'
expect "A: missing path found"             "$OUT_A" $'MISSING_PATH\tCLAUDE.md\t[0-9]+\tsrc/legacy/importer.js'
expect_not "A: live script not flagged (build)" "$OUT_A" $'MISSING_SCRIPT.*npm run build'
expect_not "A: live path not flagged"      "$OUT_A" $'MISSING_PATH.*src/index.js'
expect "A: AGENTS.md duplicate found"      "$OUT_A" $'DUP_OF_AGENTS\tCLAUDE.md'
expect "A: AGENTS.md not imported warned"  "$OUT_A" 'AGENTS_NOT_IMPORTED'
expect "A: oversize CLAUDE.md flagged"     "$OUT_A" $'SIZE_OVER\tCLAUDE.md'
expect "A: non-git project reported"       "$OUT_A" $'GIT\tCLAUDE.md\t\tno-git'
expect_not "A: safety rule is not a finding" "$OUT_A" 'rm -rf'

# --- Fixture B: memory index ------------------------------------------------
B="$TMP/project-b"; mkdir -p "$B"; M="$TMP/memory-b"; mkdir -p "$M"
cat > "$M/MEMORY.md" <<'EOF'
- [Migrate to pnpm](project_pnpm_migration.md) - DONE: migration finished and merged last month
- [Testing prefs](feedback_testing.md) - integration tests must hit a real database, never mocks
- [Testing prefs again](feedback_testing_db.md) - do not mock the database in tests, use a real one
- [Old API notes](gone.md) - notes about the v1 API
EOF
printf -- '---\nname: pnpm\ndescription: pnpm migration\nmetadata:\n  type: project\n---\n\nMigration to pnpm is complete.\n' > "$M/project_pnpm_migration.md"
printf -- '---\nname: testing\ndescription: testing\nmetadata:\n  type: feedback\n---\n\nIntegration tests must hit a real database, not mocks.\n' > "$M/feedback_testing.md"
printf -- '---\nname: testing-db\ndescription: testing db\nmetadata:\n  type: feedback\n---\n\nIntegration tests must hit a real database, not mocks.\n' > "$M/feedback_testing_db.md"
printf 'Unlinked leftover note.\n' > "$M/orphan_note.md"

OUT_B=$(bash "$CHECK" --project "$B" --memory-dir "$M" 2>/dev/null)
expect "B: broken index link found"        "$OUT_B" $'BROKEN_LINK\tMEMORY.md?.*gone.md|BROKEN_LINK.*gone.md'
expect "B: orphan memory found"            "$OUT_B" $'ORPHAN_MEMORY.*orphan_note.md'
expect "B: overlapping memories detected"  "$OUT_B" 'DUP_LINE.*feedback_testing'
expect "B: memory dir used"                "$OUT_B" $'MEMORY_DIR\t.*memory-b\t\texists'

# --- Read-only guarantee ----------------------------------------------------
BEFORE=$(find "$TMP" -type f -exec cksum {} + | sort)
bash "$CHECK" --project "$A" --memory-dir "$M" >/dev/null 2>&1
AFTER=$(find "$TMP" -type f -exec cksum {} + | sort)
[ "$BEFORE" = "$AFTER" ] && pass "checker modified no files" || fail "checker modified files"

[ $FAILED = 0 ] && echo "All checks passed." || echo "Some checks failed."
exit $FAILED
