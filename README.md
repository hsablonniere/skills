# Skills

Personal AI agent skills for Claude Code, Codex, and other compatible agents.

## Installation

```bash
# All skills
npx skills add hsablonniere/skills --all

# A specific skill
npx skills add hsablonniere/skills --skill commit

# Target specific agents
npx skills add hsablonniere/skills -a claude-code -a codex
```

## Available Skills

| Skill | Description |
|-------|-------------|
| [commit](skills/commit/) | Create clean, conventional git commits |
| [herdr-worktree](skills/herdr-worktree/) | Create git worktrees inside the project and open them as Herdr spaces |
| [interview](skills/interview/) | Deep Q&A to explore and clarify an idea |
| [issue](skills/issue/) | Create issues focused on the problem, not the solution |
| [markdown-preview](skills/markdown-preview/) | Show a markdown draft in a live preview pane beside the agent, inside Herdr |
| [paper-review](skills/paper-review/) | Conversational code review in a markdown file you annotate and the agent acts on |
| [pull-request](skills/pull-request/) | Create Pull Requests / Merge Requests |
