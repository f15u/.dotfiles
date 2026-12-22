# AI skills

Skills vendored in repo, laid out as the `skills` CLI expects (project scope). Nix links `.agents/skills` to `~/.agents/skills` and `~/.config/opencode/skills`, `.claude/skills` to `~/.claude/skills`, as out-of-store symlinks. Edits are live at once; no switch needed. Never write via the `~` paths.

## Layout

- `.agents/skills/<name>` = real files (canonical).
- `.claude/skills/<name>` = symlink `../../.agents/skills/<name>`, made by the CLI.
- `skills-lock.json` = source and hash per skill. Every skill in `.agents/skills` has an entry.

## Add Skill

Agent: do this, no ask user. Run from `~/.dotfiles/module/ai-skills`.

1. `pnpm dlx skills add <owner/repo> --skill <name> -a claude-code -a universal --yes`
2. Check no `node_modules` in `.agents/skills/<name>`.
3. No commit unless asked.

Without `-a universal`, the CLI writes real files into `.claude/skills` and skips `.agents/skills`.

Example: poteto statechart = `cursor/plugins`, skill `statechart`.

## Update Skills

1. `pnpm dlx skills update --project --yes`
2. `git diff --stat .`. Review.
3. No commit unless asked.

Restore links from lock: `pnpm dlx skills experimental_install -a claude-code -a universal --yes`.

Remove skill: `pnpm dlx skills remove <name> -a claude-code -a universal --yes`.

Update compares upstream hash with lock hash. It overwrites local edits only when upstream changed.
