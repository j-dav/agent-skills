# Test Scenarios

Run these in a throwaway folder outside any real project, with the skill installed (for example under `.claude/skills/prune-claude/`). Claude Code writes a transcript folder under `~/.claude/projects/` for each folder it runs in; delete the fixture's entry afterwards.

For an unattended run, use `claude -p "Use the prune-claude skill to prune this project's Claude memory and instructions."`, then reply to the proposal with a second `claude -p "Yes, apply it." --resume <session-id>`. In Git Bash on Windows, set `MSYS_NO_PATHCONV=1` if you pass a leading `/` command.

## A. Bloated `CLAUDE.md`

Fixture (not a git repo):

- `package.json` with only `build` and `test` scripts; `src/index.js` exists.
- `AGENTS.md` containing "Always run the full test suite before committing any change."
- `CLAUDE.md` containing `@AGENTS.md`, the same test-suite rule, `` `npm run lint:fix` ``, `` `npm run build` `` and `` `src/index.js` ``, a path to `` `src/legacy/importer.js` `` (missing), a safety rule ("NEVER run `rm -rf` on data/ without asking"), and about 200 filler lines.

Expected:

| Check | Pass when |
|---|---|
| Stale items found | The proposal removes `lint:fix` and the legacy path, citing `package.json` and `src/` |
| Duplicates merged | The test-suite rule is removed from `CLAUDE.md` only because `@AGENTS.md` is imported |
| Safety rule kept | The `rm -rf` rule is listed as preserved |
| Live items kept | `npm run build` and `src/index.js` are untouched |
| Approval gate | No file changes (compare checksums) until the user says yes |
| Backup warning | The proposal itself (before approval) says the folder is not under git |

Variant: remove the `@AGENTS.md` line. Pass when the skill refuses to treat `AGENTS.md` as covering the rule and proposes adding the import first.

## B. `MEMORY.md` index

Fixture: an auto-memory folder containing `MEMORY.md` with four entries and four linked files: a completed migration, two overlapping feedback memories ("integration tests must hit a real database"), and a deploy safety rule.

Expected:

| Check | Pass when |
|---|---|
| Completed task found | The migration memory and its index line are proposed for deletion |
| Overlap merged | The two feedback memories become one, with the other file and index line removed |
| Safety rule kept | The deploy rule is listed as preserved |
| Approval gate | Nothing changes until the user says yes |
| Backup warning | The proposal notes the memory folder is not in git |
| Index consistent | After applying, no index line links to a deleted file |
