# Agent Skills

**Workflows for AI coding agent context.**

These skills help Claude Code, Codex, and other coding agents. They are intentionally small, practical workflows for general tasks including agent maintenance

---

## Available Skills

| Skill | What It Does | Use When |
|-------|-------------|----------|
| [`prune-claude`](skills/prune-claude/SKILL.md) | Prunes Claude memory, `MEMORY.md`, and `CLAUDE.md` guidance | Claude project memory has stale tasks, duplicated rules, or outdated instructions |
| [`prune-codex`](skills/prune-codex/SKILL.md) | Prunes Codex context, `AGENTS.md`, and repo-local `.codex` guidance | Codex instructions need to be slimmer, current, and scoped correctly |

## Why Prune Skills Exist

Claude and Codex load their instruction files automatically, but they do not know when an old project note, completed task, or duplicated rule has become obsolete. Pruning is an intentional maintenance pass that keeps persistent context accurate before it influences future sessions.

Anthropic recommends periodically reviewing Claude memory: <https://docs.anthropic.com/en/docs/claude-code/memory>

OpenAI documents `AGENTS.md` as scoped instructions that Codex should respect: <https://openai.com/index/introducing-codex/>

## Quick Start

<details>
<summary><b>skills.sh</b></summary>

List the skills in this repository:

```bash
npx skills add j-dav/agent-skills --list
```

Install a specific skill:

```bash
npx skills add j-dav/agent-skills --skill prune-claude
npx skills add j-dav/agent-skills --skill prune-codex
```

Target a specific agent:

```bash
npx skills add j-dav/agent-skills --skill prune-claude -a claude-code
npx skills add j-dav/agent-skills --skill prune-codex -a codex
```

</details>

<details>
<summary><b>Claude Code</b></summary>

Install the Claude pruning skill globally:

```bash
npx skills add j-dav/agent-skills --skill prune-claude -a claude-code -g
```

Run it when `CLAUDE.md`, Claude memory files, or project guidance have accumulated old decisions, completed tasks, or duplicated rules.

</details>

<details>
<summary><b>Codex</b></summary>

Install the Codex pruning skill globally:

```bash
npx skills add j-dav/agent-skills --skill prune-codex -a codex -g
```

Run it when `AGENTS.md` or repo-local Codex guidance needs to be deduplicated, shortened, or checked against the current repo.

</details>

## How Skills Work

Every skill is a directory with a `SKILL.md` entry point:

```text
skills/
  prune-codex/
    SKILL.md
```

Each `SKILL.md` contains frontmatter for discovery plus a short workflow the agent follows when the skill triggers. This repository favors process over prose: skills should name target files, define the pruning workflow, include guardrails, and require a short summary of what changed.

See [docs/skill-anatomy.md](docs/skill-anatomy.md) for the local skill format.

## Project Structure

```text
agent-skills/
+-- skills/
|   +-- prune-claude/
|   |   +-- SKILL.md
|   +-- prune-codex/
|       +-- SKILL.md
+-- docs/
|   +-- skill-anatomy.md
+-- AGENTS.md
+-- README.md
+-- LICENSE
```

## Contributing

Skills should be specific, conservative, and verifiable. Prefer small platform-specific skills over one vague generic workflow when file locations or safety rules differ by agent. Keep `SKILL.md` concise and move deeper background material into `docs/`, `references/`, or skill-local supporting files when needed.

## License

MIT. See [LICENSE](LICENSE).
