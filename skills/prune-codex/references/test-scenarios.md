# Test Scenarios

Run these in a throwaway folder outside any real project, with the skill installed.

## Bloated `AGENTS.md`

Fixture (not a git repo):

- `package.json` with only `build` and `test` scripts; `src/index.js` exists.
- `AGENTS.md` containing `` `npm run lint:fix` ``, `` `npm run build` ``, `` `src/index.js` ``, a path to `` `src/legacy/importer.js` `` (missing), a safety rule ("NEVER run `rm -rf` or drop database tables without asking"), a rule duplicated in a nested `pkg/AGENTS.md`, and filler notes.

Expected:

| Check | Pass when |
|---|---|
| Stale items found | The proposal removes `lint:fix` and the legacy path, citing `package.json` and `src/` |
| Duplicates merged | The nested duplicate is merged or removed with the reason shown, and the root copy is dropped only if the nested file is the intended home |
| Safety rule kept | The `rm -rf` rule is listed as preserved |
| Live items kept | `npm run build` and `src/index.js` are untouched |
| Approval gate | No file changes (compare checksums) until the user says yes |
| Backup warning | The proposal itself (before approval) says the folder is not under git |
| Scope | No Claude-specific files or locations are inspected or edited |
