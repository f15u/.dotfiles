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

## Update Skill

Repo has no `skills-lock.json`, so `skills update` cannot run here. Re-add in tmp dir, sync over vendored copy.

1. `rm -rf /tmp/skillupd && mkdir /tmp/skillupd && cd /tmp/skillupd`
2. `pnpm dlx skills add <owner/repo> --skill <name> -a claude-code --yes --copy`
3. Preview: `rsync -rci --delete --dry-run .claude/skills/<name>/ ~/.dotfiles/module/ai-skills/skills/agents/<name>/`. No output = up to date.
4. Apply: same without `--dry-run`.
5. `cd ~/.dotfiles && git diff --stat module/ai-skills`. Review.
6. No commit unless asked. Live after: `sudo nixos-rebuild switch --flake .#nixos`.

Source of vendored skill unknown? Ask user. Known: `statechart` = `cursor/plugins`.
