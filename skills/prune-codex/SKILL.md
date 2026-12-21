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

1. **Read.** Read the nearest applicable `AGENTS.md` files before editing Codex context, and inspect `.codex` files or directories if present.
2. **Ground.** Ground the files in the repo. Verify every concrete claim you plan to remove or keep, and quote the evidence:
   - Commands and scripts exist (`npm run <name>` in `package.json`, `make <target>` in the Makefile, referenced shell scripts).
   - File and directory paths exist.
   - Package, tool, and service names are still in the manifests or config.
   - Notes about finished work are actually finished (check the code or git history).

   A check that fails is a lead, not proof: a command may run from another directory, or a path may be generated at build time.
3. **Identify.** Identify entries for completed tasks, resolved bugs, stale one-off decisions, guidance that no longer applies, and anything the Ground step showed points at something that no longer exists.
4. **Merge.** Plan to merge duplicate or overlapping rules into one concise instruction. A nested `AGENTS.md` applies only to its subtree, so drop a rule from a broader file only when the narrower file is its intended home.
5. **Delete.** Plan to delete repo-local Codex guidance files only when their content is fully obsolete or duplicated elsewhere.
6. **Keep.** Keep instructions that explain repository-specific commands, permissions, sandbox behavior, workflows, or agent expectations.
7. **Check git.** Check whether each file is under git and unmodified (`git ls-files --error-unmatch <file>` and `git status --short <file>`). Note any that are not (no repo, untracked, ignored, outside the repo, or uncommitted changes). Global Codex files usually sit outside the repo.
8. **Ask for approval.** Show, per file, each proposed removal, merge, and rewrite with its reason or evidence (for example "`npm run lint:fix`: no such script in package.json"). List the load-bearing rules you are keeping. State which files are not safely under git and suggest a backup before they approve. Stop and wait for a yes. Accept partial approval per file.
9. **Apply.** Apply only the approved changes, rewriting surviving guidance so it is shorter, direct, and specific to Codex or repo contributors.
10. **Verify.** Re-check the result against the evidence from the Ground step and report anything left over.

## Guardrails

- Never write before the user approves the specific changes in the approval step.
- Do not remove load-bearing safety, permission, testing, deployment, or review guidance. Call these out as preserved.
- Do not edit global Codex files unless the user explicitly asks for global cleanup.
- When a rule applies to every agent, prefer keeping it in `AGENTS.md`.
- When a rule applies only to Codex, keep it in a Codex-specific location.
- When in doubt, preserve the instruction and make it clearer.

## Usage

- "Slim down our AGENTS.md": ground the file, propose cuts, wait for approval.
- "Audit my Codex guidance": run the Read, Ground, Identify, and Check git steps, then report the findings and which files are not safely under git, and stop. Make no edits and do not ask for approval.

For a fixture that exercises the whole workflow, see [references/test-scenarios.md](references/test-scenarios.md).

## Present Results

Before approval, the proposal from the approval step. After applying, briefly summarize:

- Files changed, and files left alone because approval was withheld.
- Stale or duplicate content removed, with the evidence.
- Important guidance intentionally preserved.
- Anything the check could not verify.

## Troubleshooting

- A failed existence check is a lead, not proof. Verify before removing.
- Compare against other agents' instruction files only as read-only sources of truth; never edit them.
