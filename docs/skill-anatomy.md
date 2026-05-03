# Skill Anatomy

This repository uses small, platform-specific skills for maintaining persistent agent context.

## Required Structure

Each skill lives in `skills/<skill-name>/` and must include `SKILL.md`:

```text
skills/
  prune-codex/
    SKILL.md
```

Use lowercase kebab-case for directory names and skill names.

## Frontmatter

Every `SKILL.md` starts with YAML frontmatter:

```markdown
---
name: prune-codex
description: Prune Codex project context and instructions. Use when asked to clean, slim, consolidate, deduplicate, or remove stale items from AGENTS.md, Codex guidance, .codex files, or Codex agent memory.
---
```

The `description` is the trigger surface. Make it explicit about when to use the skill and include likely user phrases.

## Body Sections

Use these sections unless a skill has a clear reason to differ:

- `Why This Matters` explains why the workflow exists and cites platform guidance when useful.
- `Targets` lists files or directories the skill may inspect.
- `Workflow` gives ordered steps the agent should follow.
- `Guardrails` names actions the agent should avoid.
- `Present Results` defines the final summary expected from the agent.

## Authoring Rules

- Keep skills narrow and platform-aware.
- Preserve load-bearing safety, testing, deployment, and review guidance.
- Prefer deleting stale content over rewriting everything.
- When in doubt, keep the instruction and make it clearer.
- Add scripts only when a repeated check is deterministic enough to automate.
