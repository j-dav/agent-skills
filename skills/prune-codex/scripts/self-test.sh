#!/bin/bash
# self-test.sh - verify check-stale.sh against a throwaway fixture project.
#
# The fixture lives in a temp folder that is removed on exit. Nothing outside it is touched.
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
expect() { if printf '%s\n' "$2" | grep -qE "$3"; then pass "$1"; else fail "$1"; fi; }
expect_not() { if printf '%s\n' "$2" | grep -qE "$3"; then fail "$1"; else pass "$1"; fi; }

P="$TMP/project"; mkdir -p "$P/src" "$P/pkg" "$P/.codex"
cat > "$P/package.json" <<'EOF'
{
  "name": "fixture",
  "scripts": {
    "build": "echo build",
    "test": "echo test"
  }
}
EOF
echo "x" > "$P/src/index.js"
cat > "$P/other-agent.md" <<'EOF'
- Always run the full test suite before committing any change.
EOF
cat > "$P/AGENTS.md" <<'EOF'
# Repo guidance
- NEVER run `rm -rf` or drop database tables without asking the user first.
- Always run the full test suite before committing any change.
- Run `npm run lint:fix` before committing.
- Build with `npm run build`; entry point is `src/index.js`.
- The legacy importer lives in `src/legacy/importer.js`.
EOF
cat > "$P/pkg/AGENTS.md" <<'EOF'
- Build with `npm run build`; entry point is `src/index.js`.
EOF
echo "Codex notes." > "$P/.codex/notes.md"

OUT=$(bash "$CHECK" --project "$P" --against "$P/other-agent.md" 2>/dev/null)
expect "dead npm script found"              "$OUT" $'MISSING_SCRIPT\tAGENTS.md\t[0-9]+\tnpm run lint:fix'
expect "missing path found"                 "$OUT" $'MISSING_PATH\tAGENTS.md\t[0-9]+\tsrc/legacy/importer.js'
expect_not "live script not flagged"        "$OUT" 'MISSING_SCRIPT.*npm run build'
expect_not "live path not flagged"          "$OUT" 'MISSING_PATH.*src/index.js'
expect "nested AGENTS.md discovered"        "$OUT" $'FILE\tpkg/AGENTS.md'
expect "duplicate of other agent file"      "$OUT" 'DUP_OF_OTHER_AGENT_FILE'
expect "duplicate across Codex files"       "$OUT" $'DUP_LINE\tpkg/AGENTS.md'
expect "non-git project reported"           "$OUT" $'GIT\tAGENTS.md\t\tno-git'
expect_not "no Claude locations inspected"  "$OUT" 'CLAUDE|MEMORY'
expect_not "safety rule is not a finding"   "$OUT" 'rm -rf'

BEFORE=$(find "$TMP" -type f -exec cksum {} + | sort)
bash "$CHECK" --project "$P" >/dev/null 2>&1
AFTER=$(find "$TMP" -type f -exec cksum {} + | sort)
[ "$BEFORE" = "$AFTER" ] && pass "checker modified no files" || fail "checker modified files"

[ $FAILED = 0 ] && echo "All checks passed." || echo "Some checks failed."
exit $FAILED
