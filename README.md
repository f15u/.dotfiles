# dotfiles

Multi-host flake (dendritic: `flake-parts` + `import-tree`). Hosts: `pc` (NixOS), `devbox` (remote NixOS server), `macos` (nix-darwin).

```
modules/features/<name>/default.nix   one folder per feature
modules/hosts/<name>/default.nix      one folder per host
```

Switch: `sudo nixos-rebuild switch --flake .` (pc), `darwin-rebuild switch --flake .` (macos), `nix run .#deploy` (devbox, from any client on the tailnet).

## Devbox: one-time manual steps

1. Order netcup VPS Lite 2 G12.5s. Keep it always on (billed when off).
2. Put each client's SSH public key in `modules/hosts/<host>/ssh.pub` (macos, pc); build fails while empty.
3. Tailscale admin: add `tag:server` to `tagOwners`; create a reusable auth key tagged `tag:server`; disable key expiry for tagged nodes.
4. 1Password: vault `devbox` with items `tailscale`, `claude`, `github` (fine-grained PAT per repo), each with the value in the `password` field. Create a service account with read-only access to that vault only.
5. Save the service-account token to a local file `opnix-token`. Write the netcup network settings (public addresses, gateways, DNS from the SCP Network tab) to `10-eth0.network` (`[Match] Name=eth0`, `[Network] Address=…/22`, `Address=…/64`, `Gateway=…`, `DNS=…`). Neither file is committed: this repo is public.
6. Boot a stock Linux rescue/ISO on the VPS (or upload `nix build .#nixosConfigurations.installer.config.system.build.isoImage` via SCP panel: Media > DVD Drive). Check the disk with `lsblk`; if not `/dev/vda`, edit `disko` in `modules/hosts/devbox/default.nix`.
7. Install:
   ```
   umask 022   # directories created here become /etc and /etc/systemd on the server; 0700 breaks networkd
   install -D -m 0600 opnix-token extra/etc/opnix-token
   install -D -m 0644 10-eth0.network extra/etc/systemd/network/10-eth0.network
   nix run github:nix-community/nixos-anywhere -- --flake .#devbox --extra-files extra root@<public-ip>
   ```
8. After reboot the node joins the tailnet as `devbox`. SSH on the public IP is closed; recovery is the netcup console or rescue mode.

Later updates: `nix flake update`, commit and push to `main`, then `nix run .#deploy`. It first runs `git pull --ff-only` in the server's `~/.dotfiles` (needed for the ai-skills, Claude settings and herdr config links), then `nixos-rebuild test`, then `switch`. Push before deploying: the server pulls from GitHub.

## Renew the Claude token

When `claude` on devbox reports the sign-in expired:

1. On any machine: `claude setup-token`, copy the token.
2. Paste it into the password field of the 1Password item `claude` (vault `devbox`).
3. `nix run .#deploy` (opnix rewrites the secret; new shells pick it up).

## macOS: fresh machine

1. Install Determinate Nix (the config requires it), then open a new terminal:
   ```
   curl -fsSL https://install.determinate.systems/nix | sh -s -- install
   ```
2. Install Homebrew (required: the config installs the LibreWolf cask through it, and the switch aborts without it), then open a new terminal:
   ```
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
3. Clone into `~/.dotfiles` (the config expects this exact path). A fresh Mac prompts to install the Command Line Tools for `git`; accept.
   ```
   git clone -b remove-workflow https://github.com/f15u/.dotfiles.git ~/.dotfiles
   cd ~/.dotfiles
   ```
4. First switch (bootstraps `darwin-rebuild`):
   ```
   sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake .#macos
   ```
   If it stops with "Unexpected files in /etc", rename each listed file, e.g. `sudo mv /etc/zshrc /etc/zshrc.before-nix-darwin`, then rerun.
5. Open a new terminal. From now on: `sudo darwin-rebuild switch --flake ~/.dotfiles` (the hostname is `macos` after step 4).
6. Sign in to 1Password, enable the SSH agent (Settings > Developer). If the 1Password app from nixpkgs does not integrate with the browser or SSH agent, install it from 1password.com instead.
7. Import the GPG secret key `163CB59F72D44DD0`, or signed commits fail.
8. LibreWolf: open it once so it creates its profile. Check `about:policies` shows the policies (the cask has two bundle ids and only one may be read). Check the 1Password extension connects.
9. Connect to the server: `herdr --remote ssh://f15u@devbox` (needs Tailscale signed in: open the Tailscale app or run `tailscale up`).

## PC

- Enable the 1Password SSH agent (Settings > Developer).
- Switch safely: `sudo nixos-rebuild boot --flake ~/.dotfiles`, then reboot. The previous generation stays in the boot menu. The hostname changes from `nixos` to `pc`.
