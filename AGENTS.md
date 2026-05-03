# Repository Guidelines

## Repository Overview

This is a skills-only repository for creating, refining, and packaging AI agent skills. Skills are portable instruction bundles that agents load on demand when a user request matches the skill description.

## Project Structure & Module Organization

Skills live under `skills/<skill-name>/`. Each skill must include `SKILL.md`; supporting material stays inside that directory.
Use `docs/` for repository-level authoring guidance that is too detailed for `README.md`.

Expected layout:

```text
skills/
  prune-claude/
    SKILL.md
    scripts/        # optional executable helpers
    references/     # optional deeper docs loaded only when needed
```

Use lowercase kebab-case for skill directories, for example `prune-claude`. For distribution, create `skills/<skill-name>.zip`.

## Skill Authoring Standards

Start every `SKILL.md` with YAML frontmatter. Include a concise `description` that states when the skill should be used and contains likely trigger phrases. Add `name` only if needed by the target platform.

Keep skill instructions direct and workflow-oriented. Prefer sections such as `Task`, `How It Works`, `Usage`, `Output`, `Present Results to User`, and `Troubleshooting` when they fit. Put long examples and background material under `references/`.

## Scripts & Assets

Put helper scripts in `skills/<skill-name>/scripts/`. Prefer Bash for simple automation. Use kebab-case script names, such as `fetch-logs.sh`.

For shell scripts, use `#!/bin/bash`, `set -e`, status output on stderr, and machine-readable output on stdout when practical. Include cleanup traps for temporary files. Document script usage from `SKILL.md` with examples such as:

```bash
bash skills/<skill-name>/scripts/<script-name>.sh [args]
```

## Build, Test, and Packaging Commands

There is no global build system. Use targeted validation:

- `find skills -maxdepth 2 -name SKILL.md -print` lists skill entrypoints.
- `git diff --check` catches whitespace problems.
- `bash skills/<skill-name>/scripts/<script-name>.sh --help` smoke-tests a helper script when present.
- `cd skills && zip -r <skill-name>.zip <skill-name>/` packages a skill.

## Testing Guidelines

Before committing, verify frontmatter parses as YAML, referenced files exist, scripts run locally, and instructions are specific enough for invocation. For new skills, include at least two concrete usage examples or trigger scenarios.

## Commit & Pull Request Guidelines

The current history uses short subjects such as `Initial commit`. Continue with concise imperative commits like `Add prune skill` or `Package cleanup skill`.

Pull requests should list changed skills, describe validation performed, and call out any new scripts, network access, or platform-specific installation steps. Link related issues when applicable.
