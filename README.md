# dotfiles

Multi-host flake (dendritic: `flake-parts` + `import-tree`). Hosts: `pc` (NixOS), `devbox` (remote NixOS server), `macos` (nix-darwin).

```
modules/features/<name>/default.nix   one folder per feature
modules/hosts/<name>/default.nix      one folder per host
```

Switch: `sudo nixos-rebuild switch --flake .` (pc), `darwin-rebuild switch --flake .` (macos), `nix run .#deploy` (devbox, from any client on the tailnet).

## Devbox: one-time manual steps

1. Order netcup VPS Lite 3 G12.5s. Keep it always on (billed when off).
2. Put your SSH public key(s) in `modules/hosts/devbox/authorized_keys` (build fails while empty).
3. Tailscale admin: add `tag:server` to `tagOwners`; create a reusable auth key tagged `tag:server`; disable key expiry for tagged nodes.
4. 1Password: vault `devbox` with items `tailscale` (field `auth-key`), `claude` (field `token`), `github` (field `token`, fine-grained PAT per repo). Create a service account with read-only access to that vault only.
5. Save the service-account token to a local file `opnix-token`.
6. Boot a stock Linux rescue/ISO on the VPS (or upload `nix build .#nixosConfigurations.installer.config.system.build.isoImage` via SCP panel: Media > DVD Drive). Check the disk with `lsblk`; if not `/dev/vda`, edit `disko` in `modules/hosts/devbox/default.nix`.
7. Install:
   ```
   mkdir -p extra/etc && cp opnix-token extra/etc/opnix-token && chmod 600 extra/etc/opnix-token
   nix run github:nix-community/nixos-anywhere -- --flake .#devbox --extra-files extra root@<public-ip>
   ```
8. After reboot the node joins the tailnet as `devbox`. SSH on the public IP is closed; recovery is the netcup console or rescue mode.

Later updates: `nix flake update && nix run .#deploy` (runs `test`, then `switch`).

## Renew the Claude token

When `claude` on devbox reports the sign-in expired:

1. On any machine: `claude setup-token`, copy the token.
2. Update the 1Password item `claude` field `token`.
3. `nix run .#deploy` (opnix rewrites the secret; new shells pick it up).

## Clients

- 1Password: enable the SSH agent (Settings > Developer) on pc and macos.
- macOS: import the GPG secret key `163CB59F72D44DD0`, or signed commits fail.
- Connect: `herdr --remote ssh://f15u@devbox`.
