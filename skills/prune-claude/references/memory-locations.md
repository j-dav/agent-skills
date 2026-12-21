# Claude Code Memory: Locations, Order, and Limits

Source: <https://code.claude.com/docs/en/memory>, checked December 2026. Behavior is version-dependent. If this disagrees with the live docs, trust the docs and tell the user.

## What loads, broadest to most specific

| Scope | Location | Prune policy |
|---|---|---|
| Managed policy | macOS `/Library/Application Support/ClaudeCode/CLAUDE.md`; Linux/WSL `/etc/claude-code/CLAUDE.md`; Windows `C:\Program Files\ClaudeCode\CLAUDE.md` | Read-only. Never edit. |
| User | `~/.claude/CLAUDE.md` (or `$CLAUDE_CONFIG_DIR/CLAUDE.md`) | Affects every project. Edit only after explicit confirmation. |
| Project | `./CLAUDE.md` or `./.claude/CLAUDE.md`, plus the same files in parent directories | Prune. |
| Local | `./CLAUDE.local.md` (personal, gitignored) | Prune. |
| User rules | `~/.claude/rules/**/*.md` | Affects every project. Confirm first. |
| Project rules | `./.claude/rules/**/*.md` | Prune. Rules with a `paths:` field load only when matching files are used. |
| Auto memory | `~/.claude/projects/<project>/memory/MEMORY.md` plus topic files | Prune. |

Subdirectory `CLAUDE.md`, `CLAUDE.local.md` and `.claude/rules/` load on demand, when Claude reads or edits a file in that subdirectory.

## Precedence

The docs define no override rules. Files are concatenated. Content from higher directories comes first and the closest file is read last. Within a directory `CLAUDE.local.md` follows `CLAUDE.md`. When two instructions conflict, Claude "may follow either one," so contradictions are prune targets.

## Imports

`@path/to/file` pulls a file in; paths resolve relative to the importing file, up to four hops deep. Imports inside code spans or fences are ignored. On Windows use forward slashes. **Imports organize content but do not reduce context cost.** Moving text into an import is not slimming.

## AGENTS.md

Claude Code reads `AGENTS.md` natively (v2.1.277+) **only when no `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` exists** in the working directory or above. Otherwise it is ignored unless `CLAUDE.md` imports it (`@AGENTS.md`) or the Project instructions setting is `claude-md-and-agents-md`. So a rule may be removed from `CLAUDE.md` as an `AGENTS.md` duplicate only when the import or setting is confirmed. `AGENTS.local.md`, `AGENTS.override.md` and `.agents/` are not read.

## Auto-memory folder

`~/.claude/projects/<project>/memory/`, where `<project>` is derived from the git repository (worktrees and subdirectories share one folder; outside git, the project root is used). In practice it is the project path with every non-alphanumeric character replaced by `-`, but the docs do not state the encoding, so confirm the folder exists. Overrides: the `autoMemoryDirectory` setting, `CLAUDE_CONFIG_DIR`, `CLAUDE_CODE_PROJECT_DIR_NAME`. `/memory` has an "Open auto-memory folder" action.

`MEMORY.md` is an index, one line per memory, loaded at session start. Topic files are read on demand. Memory files carry `type: user | feedback | project | reference` in frontmatter.

## Limits

| Target | Limit |
|---|---|
| `MEMORY.md` | First **200 lines or 25KB**, whichever comes first, load at session start. Everything after is dropped. |
| `CLAUDE.md` | Aim for **under 200 lines** per file. Longer files cost context and reduce adherence. |
| On-demand files (subdirectory `CLAUDE.md`, rules, their imports) | 40,000 characters per file on a 200K context window (larger windows allow more). Only the start loads. |

## Docs' advice on keeping memory current

- Review `CLAUDE.md`, nested files and rules periodically for outdated or conflicting content.
- `/doctor` prompt-audit (v2.1.283+) finds outdated, conflicting or non-existent references and proposes edits without applying them.
- Be specific: "Run `npm test` before committing" beats "Test your changes."
- Keep only every-session facts in `CLAUDE.md`. Multi-step procedures belong in a skill or a path-scoped rule.
- Must-run steps belong in hooks, not `CLAUDE.md`, which is guidance Claude may not follow strictly.
- `/context all` and the `InstructionsLoaded` hook show what actually loaded.
