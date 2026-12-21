---
name: prune-claude
description: Prune Claude project memory and instructions. Use when asked to clean, slim, consolidate, deduplicate, or remove stale items from Claude memory, MEMORY.md, CLAUDE.md, or Claude Code project guidance. Also use for "CLAUDE.md is too long", "tidy my Claude memory", and "audit my Claude context".
---

# Prune Claude Context

Refactor Claude-specific memory and instruction files for the current working directory. Nothing is written until the user approves.

## Why This Matters

Claude Code loads `CLAUDE.md` files, rules, and auto memory into every session. Anthropic's docs recommend reviewing them periodically for outdated or conflicting content, and note that long files cost context and reduce adherence: <https://code.claude.com/docs/en/memory>

This skill is for intentional maintenance. It does not replace Claude's built-in memory loading; it keeps the persistent files from becoming stale, duplicated, oversized, or misleading. Load order, paths, and limits are in [references/memory-locations.md](references/memory-locations.md).

## Targets

Edit, after approval:

- `CLAUDE.md`, `.claude/CLAUDE.md`, and `CLAUDE.local.md` in the project root and subdirectories.
- `.claude/rules/**/*.md`.
- `~/.claude/projects/<project>/memory/MEMORY.md` and its linked memory files. The path comes from the git repo and can be overridden by `autoMemoryDirectory`; the script resolves it.

Edit only after explicit confirmation, because they affect every project:

- `~/.claude/CLAUDE.md` and `~/.claude/rules/` (or `$CLAUDE_CONFIG_DIR`).

Read-only:

- Managed policy `CLAUDE.md` (organization-managed). Report problems; never edit.
- `AGENTS.md`, as a source of truth for deduplicating. Claude Code reads it only if no `CLAUDE.md` exists or `CLAUDE.md` imports it with `@AGENTS.md`.

## Workflow

1. Run the grounding check from the project directory (`<skill-dir>` is the folder containing this SKILL.md):
   ```bash
   bash <skill-dir>/scripts/check-stale.sh [--project DIR] [--memory-dir DIR] [--include-user]
   ```
   It prints tab-separated `KIND  FILE  LINE  DETAIL` lines: missing paths, imports, scripts, make targets, and packages; duplicate lines; size overruns; broken or orphaned memory links; and each file's git state. Treat findings as leads and confirm each before proposing a removal. Optionally run `/doctor` prompt-audit first; it reports outdated references without changing files.
2. Read `AGENTS.md` if present. If the script reports `AGENTS_NOT_IMPORTED`, do not treat `AGENTS.md` as covering `CLAUDE.md` rules. Propose adding `@AGENTS.md` to `CLAUDE.md` first, or keep the rules.
3. Read the target files. Identify entries for completed tasks, resolved bugs, stale one-off decisions, and anything the script flagged as pointing at something that no longer exists.
4. Find duplicate or overlapping entries (the script catches exact lines; you catch the rest) and plan one concise merged entry.
5. Plan size fixes against the limits below. Move single-area content to a path-scoped rule or skill rather than into an `@import`, which does not reduce context.
6. **Ask for approval.** Show, per file, each proposed removal, merge, and rewrite with its reason or evidence (for example "`npm run lint:fix`: no such script in package.json"). List the load-bearing rules you are keeping. Stop and wait for a yes. Accept partial approval per file.
7. If a file is not `tracked-clean` in the script's `GIT` lines (no repo, untracked, ignored, outside the repo, or uncommitted changes), tell the user and suggest a backup before they approve. Auto-memory folders usually sit outside the repo, so say so.
8. Apply only the approved changes. Delete a linked memory file only when approved and remove its index entry too.
9. Re-run the script and report any remaining findings.

## Limits

- `MEMORY.md`: only the first 200 lines or 25KB load. Keep it well under, with each index line under about 150 characters.
- `CLAUDE.md`: aim for under 200 lines per file.
- On-demand files (subdirectory `CLAUDE.md`, rules): 40,000 characters each on a 200K context; the rest is cut.

## Guardrails

- Never write before the user approves the specific changes in step 6.
- Do not delete guidance that is still load-bearing, especially safety, destructive-action, secrets, testing, deployment, and review rules. Call these out as preserved.
- When in doubt, keep the instruction and make it clearer.
- Overwrite a file only when the result is meaningfully shorter or more accurate.
- Preserve Claude-specific instructions even if they do not apply to other agents.
- Do not edit managed policy files, or user-level files without explicit confirmation.
- Must-run steps belong in hooks rather than `CLAUDE.md`; mention this, do not configure hooks here.

## Usage

- "My CLAUDE.md is too long": run the check, propose cuts that bring it under 200 lines, wait for approval.
- "Tidy my Claude memory": run the check, merge overlapping memories, drop completed ones, shorten the index, wait for approval.
- "Audit my Claude context": run the check with `--include-user` and report findings only; make no edits.

To smoke-test the script on throwaway fixtures: `bash <skill-dir>/scripts/self-test.sh`.

## Present Results

Before approval, the proposal from step 6. After applying, briefly summarize:

- Files changed, and files left alone because approval was withheld.
- Stale or duplicate content removed, with the evidence.
- Important guidance intentionally preserved.
- Anything the check could not verify.

## Troubleshooting

- `MEMORY_DIR` not found: run `/memory` and choose Open auto-memory folder, then pass `--memory-dir`.
- `MISSING_*` findings are heuristics. A command may be run from another directory or a path may be generated at build time; verify before removing.
