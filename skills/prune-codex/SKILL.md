---
name: prune-codex
description: Prune Codex project context and instructions. Use when asked to clean, slim, consolidate, deduplicate, or remove stale items from AGENTS.md, Codex guidance, .codex files, or Codex agent memory.
---

# Prune Codex Context

Refactor Codex-specific repository and user guidance for the current working directory. Nothing is written until the user approves.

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
- Other agent instruction files only as read-only sources of truth for deduplicating Codex guidance.

## Workflow

1. Run the grounding check from the project directory (`<skill-dir>` is the folder containing this SKILL.md):
   ```bash
   bash <skill-dir>/scripts/check-stale.sh [--project DIR] [--against OTHER_AGENT_FILE]...
   ```
   It prints tab-separated `KIND  FILE  LINE  DETAIL` lines: missing paths, scripts, make targets, and packages; duplicate lines; and each file's git state. Treat findings as leads and confirm each before proposing a removal.
2. Read the nearest applicable `AGENTS.md` files before editing Codex context, and inspect `.codex` files or directories if present.
3. Identify entries for completed tasks, resolved bugs, stale one-off decisions, guidance that no longer applies, and anything the script flagged as pointing at something that no longer exists.
4. Plan to merge duplicate or overlapping rules into one concise instruction.
5. Plan to delete repo-local Codex guidance files only when their content is fully obsolete or duplicated elsewhere.
6. Keep instructions that explain repository-specific commands, permissions, sandbox behavior, workflows, or agent expectations.
7. **Ask for approval.** Show, per file, each proposed removal, merge, and rewrite with its reason or evidence (for example "`npm run lint:fix`: no such script in package.json"). List the load-bearing rules you are keeping. Stop and wait for a yes. Accept partial approval per file.
8. If a file is not `tracked-clean` in the script's `GIT` lines (no repo, untracked, ignored, outside the repo, or uncommitted changes), tell the user and suggest a backup before they approve. Global Codex files usually sit outside the repo, so say so.
9. Apply only the approved changes, rewriting surviving guidance so it is shorter, direct, and specific to Codex or repo contributors.
10. Re-run the script and report any remaining findings.

## Guardrails

- Never write before the user approves the specific changes in step 7.
- Do not remove load-bearing safety, permission, testing, deployment, or review guidance. Call these out as preserved.
- Do not edit global Codex files unless the user explicitly asks for global cleanup.
- When a rule applies to every agent, prefer keeping it in `AGENTS.md`.
- When a rule applies only to Codex, keep it in a Codex-specific location.
- When in doubt, preserve the instruction and make it clearer.

## Usage

- "Slim down our AGENTS.md": run the check, propose cuts, wait for approval.
- "Audit my Codex guidance": run the check and report findings only; make no edits.

To smoke-test the script on a throwaway fixture: `bash <skill-dir>/scripts/self-test.sh`.

## Present Results

Before approval, the proposal from step 7. After applying, briefly summarize:

- Files changed, and files left alone because approval was withheld.
- Stale or duplicate content removed, with the evidence.
- Important guidance intentionally preserved.
- Anything the check could not verify.

## Troubleshooting

- `MISSING_*` findings are heuristics. A command may run from another directory or a path may be generated at build time; verify before removing.
- Pass other agents' instruction files with `--against` to find rules duplicated there. They are never analyzed or edited.
