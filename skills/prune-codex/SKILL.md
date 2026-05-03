---
name: prune-codex
description: Prune Codex project context and instructions. Use when asked to clean, slim, consolidate, deduplicate, or remove stale items from AGENTS.md, Codex guidance, .codex files, or Codex agent memory.
---

# Prune Codex Context

Refactor Codex-specific repository and user guidance for the current working directory.

## Why This Matters

Codex treats `AGENTS.md` files as persistent scoped instructions for working in a repository. OpenAI's Codex guidance says agents should respect applicable `AGENTS.md` files, including nested files with narrower scope: <https://openai.com/index/introducing-codex/>

This skill is for intentional maintenance. It does not replace Codex's built-in instruction loading; it keeps the persistent files Codex follows from becoming stale, duplicated, or misleading.

## Targets

Inspect these files when they exist and are relevant:

- `AGENTS.md` in the project root.
- Nested `AGENTS.md` files that apply to specific subdirectories.
- Repo-local `.codex` guidance files or directories.
- `~/.codex/skills/` entries only when the user is pruning installed Codex skills.
- `~/.codex/memories/` entries only when the user explicitly asks to prune global Codex memory.
- Other agent instruction files only as sources of truth for deduplicating Codex guidance.

## Workflow

1. Read the nearest applicable `AGENTS.md` files before editing Codex context.
2. Inspect `.codex` files or directories if present in the repository.
3. Remove entries for completed tasks, resolved bugs, stale one-off decisions, or guidance that no longer applies.
4. Merge duplicate or overlapping rules into one concise instruction.
5. Delete repo-local Codex guidance files only when their content is fully obsolete or duplicated elsewhere.
6. Keep instructions that explain repository-specific commands, permissions, sandbox behavior, workflows, or agent expectations.
7. Rewrite surviving guidance so it is shorter, direct, and specific to Codex or repo contributors.

## Guardrails

- Do not remove load-bearing safety, permission, testing, deployment, or review guidance.
- Do not edit global Codex files unless the user explicitly asks for global cleanup.
- When a rule applies to every agent, prefer keeping it in `AGENTS.md`.
- When a rule applies only to Codex, keep it in a Codex-specific location.
- When in doubt, preserve the instruction and make it clearer.

## Present Results

Briefly summarize:

- Files changed.
- Stale or duplicate content removed.
- Important guidance intentionally preserved.
