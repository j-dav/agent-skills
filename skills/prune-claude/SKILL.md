---
name: prune-claude
description: Prune Claude project memory and instructions. Use when asked to clean, slim, consolidate, deduplicate, or remove stale items from Claude memory, MEMORY.md, CLAUDE.md, or Claude Code project guidance.
---

# Prune Claude Context

Refactor Claude-specific memory and instruction files for the current working directory.

## Why This Matters

Claude Code loads memory files across sessions and uses `CLAUDE.md` files as project guidance. Anthropic's memory guidance recommends periodically reviewing memories so Claude uses current, accurate context: <https://docs.anthropic.com/en/docs/claude-code/memory>

This skill is for intentional maintenance. It does not replace Claude's built-in memory loading; it keeps the persistent files that Claude loads from becoming stale, duplicated, or misleading.

## Targets

Inspect these files when they exist:

- `~/.claude/projects/<project>/memory/MEMORY.md` and linked memory `.md` files.
- `CLAUDE.md` in the project root and subdirectories.
- `AGENTS.md` only as a source of truth for deduplicating Claude guidance.

## Workflow

1. Identify the Claude project memory path for the current working directory.
2. Read `AGENTS.md` first if present, then read relevant `CLAUDE.md` and memory files.
3. Remove entries for completed tasks, resolved bugs, stale one-off decisions, or guidance that no longer applies.
4. Merge duplicate or overlapping memories into one concise entry.
5. Delete individual linked memory files only when they no longer serve a purpose, and remove their index entries.
6. Rewrite memory index entries to be concise, ideally under 150 characters each.
7. Slim `CLAUDE.md` files by removing rules duplicated in `AGENTS.md`, self-evident instructions, and outdated command or architecture notes.

## Guardrails

- Do not delete guidance that is still load-bearing.
- When in doubt, keep the instruction and make it clearer.
- Overwrite a file only when the result is meaningfully shorter or more accurate.
- Preserve platform-specific Claude instructions even if they do not apply to other agents.

## Present Results

Briefly summarize:

- Files changed.
- Stale or duplicate content removed.
- Important guidance intentionally preserved.
