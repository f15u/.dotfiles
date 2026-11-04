# AI skills

Skills vendored in repo. Nix symlinks `skills/agents` and `skills/claude` to `~/.agents/skills`, `~/.claude/skills`, `~/.config/opencode/skills`. Never write via those paths.

## Layout

- `skills/agents/<name>` = real files.
- `skills/claude/<name>` = symlink `../agents/<name>`.
- `.claude/skills` = symlink `../skills/agents`. Lets `skills` CLI manage `skills/agents` from this dir. Nix ignores it.
- `skills-lock.json` = source and hash per skill. Every skill in `skills/agents` has an entry.

## Add Skill

Agent: do this, no ask user. Run all from `~/.dotfiles/module/ai-skills`.

1. `pnpm dlx skills add <owner/repo> --skill <name> -a claude-code --yes --copy`
2. `ln -s ../agents/<name> skills/claude/<name>`
3. Check no `node_modules` in `skills/agents/<name>`.
4. No commit unless asked. Live after: `sudo nixos-rebuild switch --flake .#nixos`.

Example: poteto statechart = `cursor/plugins`, skill `statechart`.

## Update Skills

Run from `~/.dotfiles/module/ai-skills`.

1. `pnpm dlx skills update --project --yes`
2. `git diff --stat .`. Review.
3. No commit unless asked. Live after: `sudo nixos-rebuild switch --flake .#nixos`.

Remove skill: `pnpm dlx skills remove <name> -a claude-code --yes`, then `rm skills/claude/<name>` (dangling link).

Update compares upstream hash with lock hash. It overwrites local edits only when upstream changed.
