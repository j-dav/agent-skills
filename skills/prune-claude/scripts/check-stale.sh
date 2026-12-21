#!/bin/bash
# check-stale.sh - ground Claude Code memory and instruction files in the repo.
#
# Finds the files Claude Code loads for a project, then reports things that are
# provably stale or oversized: missing paths, imports, npm/make scripts and
# packages, duplicate lines, oversized files, and git/backup state.
#
# Usage: bash check-stale.sh [--project DIR] [--memory-dir DIR] [--include-user] [FILE...]
# Output: tab-separated KIND, FILE, LINE, DETAIL on stdout. Status on stderr.
# Read-only: this script never modifies anything.
set -e

usage() {
  cat >&2 <<'EOF'
Usage: check-stale.sh [--project DIR] [--memory-dir DIR] [--include-user] [FILE...]

  --project DIR     Project to check (default: current directory; git root is used)
  --memory-dir DIR  Auto-memory folder (default: derived from the project, or from
                    autoMemoryDirectory in settings if present)
  --include-user    Also analyze ~/.claude/CLAUDE.md and ~/.claude/rules (read-only here)
  FILE...           Analyze only these files instead of discovering them

stdout: KIND<TAB>FILE<TAB>LINE<TAB>DETAIL. Findings are leads for judgement, not verdicts.
EOF
}

PROJECT=""; MEMDIR=""; INCLUDE_USER=0; EXPLICIT=0
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
LIST="$TMP/files"; : > "$LIST"
EXPL_LIST="$TMP/explicit"; : > "$EXPL_LIST"

while [ $# -gt 0 ]; do
  case "$1" in
    --project) PROJECT="$2"; shift 2;;
    --memory-dir) MEMDIR="$2"; shift 2;;
    --include-user) INCLUDE_USER=1; shift;;
    -h|--help) usage; exit 0;;
    -*) echo "Unknown option: $1" >&2; usage; exit 2;;
    *) printf '%s\n' "$1" >> "$EXPL_LIST"; EXPLICIT=1; shift;;
  esac
done

emit() { printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4"; }
info() { printf '%s\n' "$*" >&2; }

# --- project root -----------------------------------------------------------
START="${PROJECT:-.}"
[ -d "$START" ] || { echo "Not a directory: $START" >&2; exit 2; }
ROOT=$(cd "$START" && { git rev-parse --show-toplevel 2>/dev/null || pwd; })
ROOT=$(cd "$ROOT" && pwd)
WINROOT=$(cd "$ROOT" && { pwd -W 2>/dev/null || pwd; })
rel() { case "$1" in "$ROOT"/*) printf '%s' "${1#"$ROOT"/}";; *) printf '%s' "$1";; esac; }
IS_GIT=0; git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1 && IS_GIT=1

CFG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

# --- auto-memory folder -----------------------------------------------------
enc() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }
lower() { printf '%s' "$1" | tr 'A-Z' 'a-z'; }

settings_memory_dir() {
  local s v
  for s in "$ROOT/.claude/settings.local.json" "$ROOT/.claude/settings.json" "$CFG/settings.json"; do
    [ -f "$s" ] || continue
    v=$(grep -o '"autoMemoryDirectory"[[:space:]]*:[[:space:]]*"[^"]*"' "$s" 2>/dev/null | sed 's/.*:[[:space:]]*"\(.*\)"/\1/' | head -n 1 || true)
    if [ -n "$v" ]; then
      case "$v" in "~/"*) v="$HOME/${v#\~/}";; esac
      printf '%s' "$v"; return 0
    fi
  done
  return 0
}

resolve_memory_dir() {
  [ -n "$MEMDIR" ] && return 0
  local v cands common top c want n
  v=$(settings_memory_dir)
  if [ -n "$v" ]; then MEMDIR="$v"; info "Using autoMemoryDirectory from settings: $v"; return 0; fi
  cands="$WINROOT"
  common=$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null || true)
  if [ -n "$common" ]; then
    top=$(cd "$ROOT" && cd "$common/.." 2>/dev/null && { pwd -W 2>/dev/null || pwd; }) || top=""
    [ -n "$top" ] && cands="$cands
$top"
  fi
  [ -d "$CFG/projects" ] || return 0
  while IFS= read -r c; do
    [ -z "$c" ] && continue
    want=$(lower "$(enc "$c")")
    while IFS= read -r n; do
      [ -z "$n" ] && continue
      if [ "$(lower "$n")" = "$want" ] && [ -d "$CFG/projects/$n/memory" ]; then
        MEMDIR="$CFG/projects/$n/memory"; return 0
      fi
    done < <(ls -1 "$CFG/projects" 2>/dev/null || true)
  done <<EOF
$cands
EOF
  return 0
}

# --- file discovery ---------------------------------------------------------
discover() {
  find "$ROOT" -maxdepth 5 \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build \) -prune -o \
    -type f \( -name CLAUDE.md -o -name CLAUDE.local.md \) -print 2>/dev/null
  [ -d "$ROOT/.claude/rules" ] && find "$ROOT/.claude/rules" -type f -name '*.md' 2>/dev/null
  [ -n "$MEMDIR" ] && [ -d "$MEMDIR" ] && find "$MEMDIR" -maxdepth 1 -type f -name '*.md' 2>/dev/null
  if [ "$INCLUDE_USER" = 1 ]; then
    [ -f "$CFG/CLAUDE.md" ] && printf '%s\n' "$CFG/CLAUDE.md"
    [ -d "$CFG/rules" ] && find "$CFG/rules" -type f -name '*.md' 2>/dev/null
  fi
  return 0
}

resolve_memory_dir
if [ "$EXPLICIT" = 1 ]; then cp "$EXPL_LIST" "$LIST"; else discover | sort -u > "$LIST"; fi

if [ -n "$MEMDIR" ]; then emit MEMORY_DIR "$MEMDIR" "" "$([ -d "$MEMDIR" ] && echo exists || echo missing)"
else
  emit MEMORY_DIR "" "" "not found; pass --memory-dir or run /memory and choose Open auto-memory folder"
fi

# Targets that must not be edited here
for m in "/Library/Application Support/ClaudeCode/CLAUDE.md" "/etc/claude-code/CLAUDE.md" "C:/Program Files/ClaudeCode/CLAUDE.md"; do
  [ -f "$m" ] && emit TARGET_READONLY "$m" "" "managed policy; never edit"
done
if [ "$INCLUDE_USER" = 0 ]; then
  [ -f "$CFG/CLAUDE.md" ] && emit TARGET_CONFIRM "$CFG/CLAUDE.md" "" "user-level; affects every project; needs explicit confirmation"
  [ -d "$CFG/rules" ] && emit TARGET_CONFIRM "$CFG/rules" "" "user-level rules; affects every project; needs explicit confirmation"
fi

# --- manifests --------------------------------------------------------------
PKGS="$TMP/pkgs"; find "$ROOT" -maxdepth 4 \( -name node_modules -o -name .git \) -prune -o -type f -name package.json -print 2>/dev/null > "$PKGS" || true
MAKES="$TMP/makes"; find "$ROOT" -maxdepth 3 \( -name node_modules -o -name .git \) -prune -o -type f \( -name Makefile -o -name makefile -o -name GNUmakefile \) -print 2>/dev/null > "$MAKES" || true
SCRIPTS="$TMP/scripts"; : > "$SCRIPTS"
while IFS= read -r pj; do
  [ -z "$pj" ] && continue
  awk '/"scripts"[[:space:]]*:[[:space:]]*\{/ {on=1; next}
       on && /^[[:space:]]*\}/ {on=0}
       on && match($0, /^[[:space:]]*"[^"]+"/) { s=substr($0,RSTART,RLENGTH); gsub(/^[[:space:]]*"|"$/,"",s); print s }' "$pj" >> "$SCRIPTS"
done < "$PKGS"

# --- checks -----------------------------------------------------------------
check_pkg() { # file line name
  local pj
  [ -s "$PKGS" ] || return 0
  while IFS= read -r pj; do
    grep -qF "\"$3\"" "$pj" 2>/dev/null && return 0
  done < "$PKGS"
  emit MISSING_PACKAGE "$(rel "$1")" "$2" "$3 (not in any package.json)"
  return 0
}

check_word() { # file line word
  local f="$1" n="$2" w="$3" slash=0 kind
  w=$(printf '%s' "$w" | sed -E "s/^[(\"']+//; s/[,.;:)\"']+\$//")
  case "$w" in
    ''|-*|*://*|*'<'*|*'>'*|*'$'*|*'*'*|*'{'*|*'|'*|*'='*|'~'*|/*|'#'*) return 0;;
    and/or|y/n|yes/no|i/o|w/o|n/a|read/write|input/output) return 0;;
  esac
  if printf '%s' "$w" | grep -qE '^@[a-z0-9][a-z0-9._~-]*/[a-z0-9._~-]+$'; then check_pkg "$f" "$n" "$w"; return 0; fi
  case "$w" in @*) return 0;; esac
  w=${w%%#*}
  w=$(printf '%s' "$w" | sed -E 's/:[0-9]+(-[0-9]+)?$//')
  case "$w" in */*) slash=1;; esac
  if [ $slash = 0 ]; then
    printf '%s' "$w" | grep -qiE '\.(md|json|jsonc|sh|bash|zsh|ps1|ts|tsx|js|jsx|mjs|cjs|py|rb|go|rs|java|kt|yml|yaml|toml|txt|cfg|ini|html|css|sql)$' || return 0
    case "$(lower "$w")" in node.js|next.js|vue.js|nuxt.js|express.js|react.js|d3.js|three.js) return 0;; esac
  fi
  if [ -e "$ROOT/$w" ] || [ -e "$(dirname "$f")/$w" ]; then return 0; fi
  if [ $slash = 0 ]; then
    [ -n "$(find "$ROOT" -maxdepth 6 \( -name node_modules -o -name .git \) -prune -o -name "$w" -print -quit 2>/dev/null)" ] && return 0
    kind=MISSING_FILE_BARE
  else
    kind=MISSING_PATH
  fi
  emit "$kind" "$(rel "$f")" "$n" "$w"
  return 0
}

PM_BUILTINS=" install i add remove rm uninstall update up upgrade dlx exec x create init link unlink publish pack audit outdated why ls list info config cache store rebuild prune dedupe patch workspace workspaces run help version login logout whoami ci cache set get env fund doctor "

check_commands() { # file line text
  local f="$1" n="$2" t="$3" m pm a b name pkg
  while IFS= read -r m; do
    [ -z "$m" ] && continue
    m=$(printf '%s' "$m" | sed -E 's/^[^A-Za-z0-9]+//')
    set -- $m
    pm="$1"; a="${2:-}"; b="${3:-}"
    if [ "$a" = "run" ]; then name="$b"
    else
      name="$a"
      case "$pm" in
        npm) case "$name" in test|start|stop|restart) ;; *) continue;; esac;;
        bun) [ "$name" = test ] && continue; case "$PM_BUILTINS" in *" $name "*) continue;; esac;;
        *) case "$PM_BUILTINS" in *" $name "*) continue;; esac;;
      esac
    fi
    case "$name" in ''|-*|*/*|*.ts|*.js|*.mjs|*.cjs|*.py|*.sh) continue;; esac
    if ! grep -qxF -- "$name" "$SCRIPTS" 2>/dev/null; then
      if [ -s "$PKGS" ]; then emit MISSING_SCRIPT "$(rel "$f")" "$n" "$pm${a:+ $a}${b:+ $b}"
      else emit MISSING_SCRIPT "$(rel "$f")" "$n" "$pm${a:+ $a}${b:+ $b} (no package.json found)"; fi
    fi
  done < <(printf '%s\n' "$t" | grep -oE '(^|[^A-Za-z0-9_-])(npm|pnpm|yarn|bun)[[:space:]]+(run[[:space:]]+)?[A-Za-z0-9:_.-]+' || true)

  while IFS= read -r m; do
    [ -z "$m" ] && continue
    name=$(printf '%s' "$m" | awk '{print $NF}')
    case "$name" in -*|make) continue;; esac
    if [ ! -s "$MAKES" ]; then emit MISSING_MAKE_TARGET "$(rel "$f")" "$n" "make $name (no Makefile found)"; continue; fi
    local found=0 mk
    while IFS= read -r mk; do
      grep -Eq "^$name[[:space:]]*:([^=]|\$)|^\.PHONY:.*[[:space:]]$name([[:space:]]|\$)" "$mk" 2>/dev/null && found=1
    done < "$MAKES"
    [ $found = 1 ] || emit MISSING_MAKE_TARGET "$(rel "$f")" "$n" "make $name"
  done < <(printf '%s\n' "$t" | grep -oE '(^|[^A-Za-z0-9_-])make[[:space:]]+[A-Za-z0-9_.-]+' | sed -E 's/^[^A-Za-z0-9]+//' || true)

  case "$t" in *" -g"*|*"--global"*) return 0;; esac
  while IFS= read -r m; do
    [ -z "$m" ] && continue
    for pkg in $(printf '%s' "$m" | sed -E 's/^[^A-Za-z0-9]+//' | cut -d' ' -f3-); do
      case "$pkg" in -*|.*|*/*|*:*) continue;; esac
      pkg=$(printf '%s' "$pkg" | sed -E 's/(.)@[^@]*$/\1/')
      check_pkg "$f" "$n" "$pkg"
    done
  done < <(printf '%s\n' "$t" | grep -oE '(^|[^A-Za-z0-9_-])(npm|pnpm|yarn|bun)[[:space:]]+(install|add|i)[[:space:]]+[A-Za-z@][^`&;|]*' || true)
  return 0
}

check_import() { # file line token
  local f="$1" n="$2" t="$3" p
  p=$(printf '%s' "$t" | sed -E 's/^@//; s/[,;:)]+$//')
  case "$p" in ~*|/*) return 0;; esac
  case "$p" in */*|*.*) ;; *) return 0;; esac
  printf '%s' "$t" | grep -qE '^@[a-z0-9][a-z0-9._~-]*/[a-z0-9._~-]+$' && ! printf '%s' "$p" | grep -qE '\.(md|txt)$' && return 0
  [ -e "$(dirname "$f")/$p" ] || emit MISSING_IMPORT "$(rel "$f")" "$n" "@$p"
  return 0
}

analyze_file() {
  local f="$1" n=0 fence=0 line seg w imp
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n+1)); line=${line%$'\r'}
    case "$line" in '```'*|'~~~'*) fence=$((1-fence)); continue;; esac
    if [ $fence = 1 ]; then seg="$line"
    else
      seg=$(printf '%s\n' "$line" | grep -o '`[^`]*`' | tr -d '`' || true)
      while IFS= read -r imp; do
        [ -n "$imp" ] && check_import "$f" "$n" "$imp"
      done < <(printf '%s\n' "$line" | sed 's/`[^`]*`//g' | grep -oE '(^|[[:space:]])@[^[:space:]]+' | sed -E 's/^[[:space:]]+//' || true)
      # markdown links to local files
      while IFS= read -r w; do
        [ -n "$w" ] && check_word "$f" "$n" "$w"
      done < <(printf '%s\n' "$line" | grep -oE '\]\([^)#]+' | sed 's/^](//' | grep -vE '^[a-z]+:' || true)
    fi
    [ -z "$seg" ] && continue
    check_commands "$f" "$n" "$seg"
    while IFS= read -r w; do
      [ -n "$w" ] && check_word "$f" "$n" "$w"
    done < <(printf '%s\n' "$seg" | tr -s ' \t' '\n\n')
  done < "$f"
  return 0
}

check_size() { # file
  local f="$1" lines bytes chars b
  lines=$(wc -l < "$f" | tr -d ' '); bytes=$(wc -c < "$f" | tr -d ' ')
  b=$(basename "$f")
  emit FILE "$(rel "$f")" "" "lines=$lines bytes=$bytes"
  if [ "$b" = "MEMORY.md" ] && [ -n "$MEMDIR" ] && [ "$(dirname "$f")" = "$MEMDIR" ]; then
    if [ "$lines" -gt 200 ] || [ "$bytes" -gt 25000 ]; then
      emit SIZE_OVER "$(rel "$f")" "" "MEMORY.md loads only the first 200 lines or 25KB; the rest is dropped (lines=$lines bytes=$bytes)"
    elif [ "$lines" -gt 160 ] || [ "$bytes" -gt 20000 ]; then
      emit SIZE_NEAR "$(rel "$f")" "" "MEMORY.md is near the 200 line / 25KB load limit (lines=$lines bytes=$bytes)"
    fi
    awk -v max=150 'length($0) > max { printf "LONG_INDEX_ENTRY\t%s\t%d\t%d chars (target under %d)\n", FILENAME, FNR, length($0), max }' "$f" | sed "s#\t$f\t#\t$(rel "$f")\t#"
    return 0
  fi
  case "$b" in
    CLAUDE.md|CLAUDE.local.md)
      [ "$lines" -gt 200 ] && emit SIZE_OVER "$(rel "$f")" "" "over the recommended 200 lines per CLAUDE.md (lines=$lines)";;
  esac
  chars=$(wc -m < "$f" | tr -d ' ')
  [ "$chars" -gt 40000 ] && emit SIZE_OVER "$(rel "$f")" "" "over 40,000 characters; on-demand files are truncated at this size on a 200K context (chars=$chars)"
  return 0
}

check_memory_index() { # MEMORY.md path
  local idx="$1" dir link base n f
  dir=$(dirname "$idx")
  n=0
  while IFS= read -r link; do
    n=$((n+1))
    [ -z "$link" ] && continue
    [ -e "$dir/$link" ] || emit BROKEN_LINK "$(rel "$idx")" "" "$link (linked memory file missing)"
  done < <(grep -oE '\]\([^)]*\.md\)' "$idx" | sed -E 's/^\]\(//; s/\)$//' | grep -vE '://' || true)
  while IFS= read -r f; do
    base=$(basename "$f")
    [ "$base" = "MEMORY.md" ] && continue
    grep -qF "$base" "$idx" || emit ORPHAN_MEMORY "$(rel "$f")" "" "not linked from MEMORY.md"
  done < <(find "$dir" -maxdepth 1 -type f -name '*.md' 2>/dev/null)
  return 0
}

git_state() { # file
  local f="$1"
  [ "$IS_GIT" = 1 ] || { echo "no-git"; return 0; }
  case "$f" in "$ROOT"/*) ;; *) echo "outside-repo"; return 0;; esac
  if git -C "$ROOT" check-ignore -q -- "$f" 2>/dev/null; then echo "ignored"; return 0; fi
  if ! git -C "$ROOT" ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then echo "untracked"; return 0; fi
  if [ -n "$(git -C "$ROOT" status --porcelain -- "$f" 2>/dev/null)" ]; then echo "tracked-dirty"; else echo "tracked-clean"; fi
  return 0
}

AGENTS=""
[ -f "$ROOT/AGENTS.md" ] && AGENTS="$ROOT/AGENTS.md"

info "Project root: $ROOT"
info "Files to analyze: $(grep -c . "$LIST" || true)"

while IFS= read -r f; do
  [ -z "$f" ] && continue
  [ -f "$f" ] || { emit MISSING_FILE "$f" "" "file not found"; continue; }
  check_size "$f"
  emit GIT "$(rel "$f")" "" "$(git_state "$f")"
  analyze_file "$f"
  [ "$(basename "$f")" = "MEMORY.md" ] && check_memory_index "$f"
done < "$LIST"

# AGENTS.md bridge: Claude Code ignores AGENTS.md when a CLAUDE.md exists, unless imported.
if [ -n "$AGENTS" ]; then
  HAS_CLAUDE=0; IMPORTS=0
  while IFS= read -r f; do
    case "$(basename "$f")" in CLAUDE.md|CLAUDE.local.md) HAS_CLAUDE=1;; esac
    grep -qE '^[[:space:]]*@(\./)?(\.claude/)?AGENTS\.md' "$f" 2>/dev/null && IMPORTS=1
  done < "$LIST"
  if [ $HAS_CLAUDE = 1 ] && [ $IMPORTS = 0 ]; then
    emit AGENTS_NOT_IMPORTED "AGENTS.md" "" "a CLAUDE.md exists but none imports @AGENTS.md; Claude Code will not read AGENTS.md unless the instruction-files setting includes it. Do not remove rules from CLAUDE.md as duplicates of AGENTS.md without confirming."
  elif [ $HAS_CLAUDE = 1 ]; then
    emit AGENTS_IMPORTED "AGENTS.md" "" "imported via @AGENTS.md; duplicates of AGENTS.md in CLAUDE.md are safe to remove"
  fi
fi

# Duplicate lines: against AGENTS.md and across the analyzed files (exact match after normalizing)
DUPLIST="$TMP/dup"; grep -v -F -x -- "$AGENTS" "$LIST" > "$DUPLIST" 2>/dev/null || cp "$LIST" "$DUPLIST"
if [ -s "$DUPLIST" ]; then
  FILES_ARGS=()
  while IFS= read -r f; do [ -f "$f" ] && FILES_ARGS+=("$f"); done < "$DUPLIST"
  if [ ${#FILES_ARGS[@]} -gt 0 ]; then
    awk -v agents="$AGENTS" -v root="$ROOT/" '
      function norm(s,  l) { l=tolower(s); gsub(/\r/,"",l); sub(/^[ \t]*([-*+]|[0-9]+\.)[ \t]+/,"",l); gsub(/[*_`]/,"",l); gsub(/[ \t]+/," ",l); sub(/^ /,"",l); sub(/[ .;:]+$/,"",l); return l }
      function rel(p) { return (index(p, root) == 1) ? substr(p, length(root)+1) : p }
      FILENAME == agents { k = norm($0); if (length(k) >= 25 && k !~ /^#/) ag[k] = FNR; next }
      { k = norm($0)
        if (length(k) < 25 || k ~ /^#/ || k ~ /^---/ || k ~ /^(name|description|type|metadata):/) next
        if (k in ag) printf "DUP_OF_AGENTS\t%s\t%d\tsame as AGENTS.md line %d: %s\n", rel(FILENAME), FNR, ag[k], substr($0, 1, 80)
        else if (k in seen) printf "DUP_LINE\t%s\t%d\tsame as %s: %s\n", rel(FILENAME), FNR, seen[k], substr($0, 1, 80)
        else seen[k] = rel(FILENAME) ":" FNR }
    ' ${AGENTS:+"$AGENTS"} "${FILES_ARGS[@]}"
  fi
fi

info "Done. Findings are leads: confirm each against the repo before proposing a removal."
exit 0
