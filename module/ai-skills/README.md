# AI skills

Skills vendored in repo. Nix symlinks them to `~/.agents/skills`, `~/.claude/skills`, `~/.config/opencode/skills`. Never write via those paths.

## Layout

- `skills/agents/<name>` = real files.
- `skills/claude/<name>` = symlink `../agents/<name>`.

## Add Skill

Agent: do this, no ask user.

1. `mkdir -p /tmp/skillinst && cd /tmp/skillinst && pnpm dlx skills add <owner/repo> --skill <name> -a claude-code --yes --copy`
2. Result in `/tmp/skillinst/.claude/skills/<name>`. Ignore `skills-lock.json`.
3. `cd ~/.dotfiles/module/ai-skills/skills`
4. `cp -r /tmp/skillinst/.claude/skills/<name> agents/<name>`
5. `ln -s ../agents/<name> claude/<name>`
6. Check no `node_modules` in copy.
7. No commit unless asked. Live after switch (last step below).

Example: poteto `statechart` = `cursor/plugins`, skill `statechart`.

## Update Skills

1. `cd /home/f15u/.dotfiles`
2. `pnpx skills update --project --yes`
3. `git add .agents/skills skills-lock.json`
4. Review changes.
5. `sudo nixos-rebuild switch --flake .#nixos`
