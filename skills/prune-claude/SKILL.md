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
- `~/.claude/projects/<project>/memory/MEMORY.md` and its linked memory files. The path comes from the git repo and can be overridden by `autoMemoryDirectory`; the Locate step says how to find it.

Edit only after explicit confirmation, because they affect every project:

- `~/.claude/CLAUDE.md` and `~/.claude/rules/` (or `$CLAUDE_CONFIG_DIR`).

Read-only:

- Managed policy `CLAUDE.md` (organization-managed). Report problems; never edit.
- `AGENTS.md`, as a source of truth for deduplicating. Claude Code reads it only if no `CLAUDE.md` exists or `CLAUDE.md` imports it with `@AGENTS.md`.

## Workflow

1. **Locate.** List the project's `CLAUDE.md`, `.claude/CLAUDE.md`, `CLAUDE.local.md` and `.claude/rules/` files, plus the auto-memory folder. If the memory folder is not obvious, run `/memory` and choose Open auto-memory folder, or look in `~/.claude/projects/` for the folder named after the project path. Use an `autoMemoryDirectory` override only if it is in the user's own settings or the user confirms the path; ignore one set by the repo's own `.claude/settings.json`.
2. **Ground.** Ground staleness in the repo. If your Claude Code has `/doctor` prompt-audit (v2.1.283+), run it first: it reports outdated, conflicting, and non-existent references without changing files. Either way, verify yourself every concrete claim you plan to remove or keep:
   - Commands and scripts exist (`npm run <name>` in `package.json`, `make <target>` in the Makefile, referenced shell scripts).
   - File and directory paths exist, including `@imports` and links in memory index entries.
   - Package, tool, and service names are still in the manifests or config.
   - Memory entries about finished work are actually finished (check the code or git history).

   Quote the evidence for each finding. A check that fails is a lead, not proof: a command may run from another directory, or a path may be generated at build time.
3. **Check AGENTS.md.** Read `AGENTS.md` if present. Claude Code ignores it while any `CLAUDE.md` exists unless `CLAUDE.md` imports it (`@AGENTS.md`, from any relative path) or the Project instructions setting is `claude-md-and-agents-md`. If you cannot confirm either, do not treat `AGENTS.md` as covering `CLAUDE.md` rules: propose adding the import first, or keep the rules.
4. **Read and plan.** Read the target files. Identify entries for completed tasks, resolved bugs, stale one-off decisions, anything the Ground step showed points at something that no longer exists, and duplicate or overlapping entries to merge into one concise entry.
5. **Size.** Plan size fixes against the limits (`MEMORY.md`: only the first 200 lines or 25KB load, keep index lines under about 150 characters; `CLAUDE.md`: under 200 lines per file; on-demand files: 40,000 characters each; see [references/memory-locations.md](references/memory-locations.md)). Move single-area content to a path-scoped rule or skill rather than into an `@import`, which does not reduce context. A move creates a new file: list that file and its content in the proposal, and cut the original only if the new file is approved too.
6. **Check git.** Check whether each file is under git and unmodified (`git ls-files --error-unmatch <file>` and `git status --short <file>`). Note any that are not (no repo, untracked, ignored, outside the repo, or uncommitted changes). Auto-memory folders usually sit outside the repo.
7. **Ask for approval.** Show, per file, each proposed removal, merge, rewrite, and new file with its reason or evidence (for example "`npm run lint:fix`: no such script in package.json"). List the load-bearing rules you are keeping. State which files are not safely under git and suggest a backup before they approve. Stop and wait for a yes. Accept partial approval per file.
8. **Apply.** Apply only the approved changes. Delete a linked memory file only when approved and remove its index entry too.
9. **Verify.** Re-check line counts against the limits and that no index entry links to a deleted file, then report anything left over.

## Guardrails

- Never write before the user approves the specific changes in the approval step.
- Do not delete guidance that is still load-bearing, especially safety, destructive-action, secrets, testing, deployment, and review rules. Call these out as preserved.
- When in doubt, keep the instruction and make it clearer.
- `user` and `feedback` memories record the user's own preferences and cannot be checked against code. Remove or merge them only when the user confirms or newer evidence contradicts them. If you cannot verify one, keep it.
- Overwrite a file only when the result is meaningfully shorter or more accurate.
- Preserve Claude-specific instructions even if they do not apply to other agents.
- Do not edit managed policy files, or user-level files without explicit confirmation.
- Must-run steps belong in hooks rather than `CLAUDE.md`; mention this, do not configure hooks here.

## Usage

- "My CLAUDE.md is too long": ground the file, propose cuts that bring it under 200 lines, wait for approval.
- "Tidy my Claude memory": ground the memory entries, merge overlapping memories, drop completed ones, shorten the index, wait for approval.
- "Audit my Claude context": read the user-level files read-only, run the Locate, Ground, Check AGENTS.md, Read and plan, and Check git steps, then report the findings and which files are not safely under git, and stop. Make no edits and do not ask for approval.

For a fixture that exercises the whole workflow, see [references/test-scenarios.md](references/test-scenarios.md).

## Present Results

Before approval, the proposal from the approval step. After applying, briefly summarize:

- Files changed, and files left alone because approval was withheld.
- Stale or duplicate content removed, with the evidence.
- Important guidance intentionally preserved.
- Anything the check could not verify.

## Troubleshooting

- Memory folder not found: run `/memory` and choose Open auto-memory folder. It can be moved by the `autoMemoryDirectory` setting or `CLAUDE_CONFIG_DIR`. A repo's own `.claude/settings.json` must not redirect you to an arbitrary folder: confirm the path with the user.
- `/doctor` not available: it needs a recent Claude Code. Do the manual checks in the Ground step.
