#!/bin/bash
# check-stale.sh - ground Codex instruction files in the repo.
#
# Finds AGENTS.md files (root and nested) and repo-local .codex guidance, then
# reports things that are provably stale: missing paths, npm/make scripts and
# packages, duplicate lines, and git/backup state.
#
# Usage: bash check-stale.sh [--project DIR] [--against FILE]... [FILE...]
# Output: tab-separated KIND, FILE, LINE, DETAIL on stdout. Status on stderr.
# Read-only: this script never modifies anything.
set -e

usage() {
  cat >&2 <<'EOF'
Usage: check-stale.sh [--project DIR] [--against FILE]... [FILE...]

  --project DIR    Project to check (default: current directory; git root is used)
  --against FILE   Another agent's instruction file to use as a source of truth for
                   duplicate detection (repeatable). Never analyzed or edited.
  FILE...          Analyze only these files instead of discovering them

stdout: KIND<TAB>FILE<TAB>LINE<TAB>DETAIL. Findings are leads for judgement, not verdicts.
EOF
}

PROJECT=""; EXPLICIT=0
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
LIST="$TMP/files"; : > "$LIST"
EXPL_LIST="$TMP/explicit"; : > "$EXPL_LIST"
AGAINST="$TMP/against"; : > "$AGAINST"

while [ $# -gt 0 ]; do
  case "$1" in
    --project) PROJECT="$2"; shift 2;;
    --against) printf '%s\n' "$2" >> "$AGAINST"; shift 2;;
    -h|--help) usage; exit 0;;
    -*) echo "Unknown option: $1" >&2; usage; exit 2;;
    *) printf '%s\n' "$1" >> "$EXPL_LIST"; EXPLICIT=1; shift;;
  esac
done

emit() { printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4"; }
info() { printf '%s\n' "$*" >&2; }
lower() { printf '%s' "$1" | tr 'A-Z' 'a-z'; }

START="${PROJECT:-.}"
[ -d "$START" ] || { echo "Not a directory: $START" >&2; exit 2; }
ROOT=$(cd "$START" && { git rev-parse --show-toplevel 2>/dev/null || pwd; })
ROOT=$(cd "$ROOT" && pwd)
rel() { case "$1" in "$ROOT"/*) printf '%s' "${1#"$ROOT"/}";; *) printf '%s' "$1";; esac; }
IS_GIT=0; git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1 && IS_GIT=1

# --- file discovery ---------------------------------------------------------
discover() {
  find "$ROOT" -maxdepth 5 \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build \) -prune -o \
    -type f -name AGENTS.md -print 2>/dev/null
  [ -d "$ROOT/.codex" ] && find "$ROOT/.codex" -type f \( -name '*.md' -o -name '*.txt' \) 2>/dev/null
  return 0
}
if [ "$EXPLICIT" = 1 ]; then cp "$EXPL_LIST" "$LIST"; else discover | sort -u > "$LIST"; fi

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
  local f="$1" n="$2" t="$3" m pm a b name pkg found mk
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
    found=0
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

analyze_file() {
  local f="$1" n=0 fence=0 line seg w
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n+1)); line=${line%$'\r'}
    case "$line" in '```'*|'~~~'*) fence=$((1-fence)); continue;; esac
    if [ $fence = 1 ]; then seg="$line"
    else
      seg=$(printf '%s\n' "$line" | grep -o '`[^`]*`' | tr -d '`' || true)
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

git_state() { # file
  local f="$1"
  [ "$IS_GIT" = 1 ] || { echo "no-git"; return 0; }
  case "$f" in "$ROOT"/*) ;; *) echo "outside-repo"; return 0;; esac
  if git -C "$ROOT" check-ignore -q -- "$f" 2>/dev/null; then echo "ignored"; return 0; fi
  if ! git -C "$ROOT" ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then echo "untracked"; return 0; fi
  if [ -n "$(git -C "$ROOT" status --porcelain -- "$f" 2>/dev/null)" ]; then echo "tracked-dirty"; else echo "tracked-clean"; fi
  return 0
}

info "Project root: $ROOT"
info "Files to analyze: $(grep -c . "$LIST" || true)"

while IFS= read -r f; do
  [ -z "$f" ] && continue
  [ -f "$f" ] || { emit MISSING_FILE "$f" "" "file not found"; continue; }
  emit FILE "$(rel "$f")" "" "lines=$(wc -l < "$f" | tr -d ' ') bytes=$(wc -c < "$f" | tr -d ' ')"
  emit GIT "$(rel "$f")" "" "$(git_state "$f")"
  analyze_file "$f"
done < "$LIST"

# Duplicate lines: against --against files and across the analyzed files (exact match after normalizing)
if [ -s "$LIST" ]; then
  FILES_ARGS=(); AGAINST_ARGS=()
  while IFS= read -r f; do [ -f "$f" ] && FILES_ARGS+=("$f"); done < "$LIST"
  while IFS= read -r f; do [ -f "$f" ] && AGAINST_ARGS+=("$f"); done < "$AGAINST"
  if [ ${#FILES_ARGS[@]} -gt 0 ]; then
    awk -v nag="${#AGAINST_ARGS[@]}" -v root="$ROOT/" '
      function norm(s,  l) { l=tolower(s); gsub(/\r/,"",l); sub(/^[ \t]*([-*+]|[0-9]+\.)[ \t]+/,"",l); gsub(/[*_`]/,"",l); gsub(/[ \t]+/," ",l); sub(/^ /,"",l); sub(/[ .;:]+$/,"",l); return l }
      function rel(p) { return (index(p, root) == 1) ? substr(p, length(root)+1) : p }
      FNR == 1 { fileno++ }
      fileno <= nag { k = norm($0); if (length(k) >= 25 && k !~ /^#/) ag[k] = rel(FILENAME) ":" FNR; next }
      { k = norm($0)
        if (length(k) < 25 || k ~ /^#/ || k ~ /^---/) next
        if (k in ag) printf "DUP_OF_OTHER_AGENT_FILE\t%s\t%d\tsame as %s: %s\n", rel(FILENAME), FNR, ag[k], substr($0, 1, 80)
        else if (k in seen) printf "DUP_LINE\t%s\t%d\tsame as %s: %s\n", rel(FILENAME), FNR, seen[k], substr($0, 1, 80)
        else seen[k] = rel(FILENAME) ":" FNR }
    ' ${AGAINST_ARGS[@]+"${AGAINST_ARGS[@]}"} "${FILES_ARGS[@]}"
  fi
fi

info "Done. Findings are leads: confirm each against the repo before proposing a removal."
exit 0
