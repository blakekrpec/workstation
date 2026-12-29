# LLM augments

Longer write-ups for each tool in the README's
[LLM augments](../../README.md#llm-augments) table: what it does, what's
machine-wide vs. per-repo opt-in, and how Claude actually knows to reach for
it.

These split across two roles — see [profile tiers](../../README.md#profiles)
for why:

| Tool | Role | Profile | Scope | Docs |
|---|---|---|---|---|
| [beads](beads.md) | `llm_augments` | full-only | per-repo opt-in (`bd init`) | issue tracker, agent memory |
| [graphify](graphify.md) | `llm_augments` | full-only | global | codebase → knowledge graph |
| [rtk](rtk.md) | `llm_augments` | full-only | global | strips noise from command output |
| [caveman](caveman.md) | `claude_plugins` | dev + full | global | terse output style |
