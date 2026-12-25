{inputs, ...}: let
  nixosModules = inputs.self.modules.nixos;
  homeModules = inputs.self.modules.homeManager;
  secretsDir = "/var/lib/opnix/secrets";
in {
  flake.nixosConfigurations.devbox = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};

    modules = [
      inputs.disko.nixosModules.disko
      inputs.opnix.nixosModules.default
      inputs.determinate.nixosModules.default
      nixosModules.nix
      nixosModules.tuning
      nixosModules.locale
      nixosModules.nix-ld
      nixosModules.user
      nixosModules.tailscale
      nixosModules.ssh-server
      nixosModules.hardening
      nixosModules.claude
      nixosModules.herdr-server
      ({
        config,
        lib,
        modulesPath,
        ...
      }: {
        imports = [(modulesPath + "/profiles/qemu-guest.nix")];

        nixpkgs.hostPlatform = "x86_64-linux";
        system.stateVersion = "26.11";

        networking.hostName = "devbox";

        # Addresses are not committed: /etc/systemd/network/10-eth0.network is
        # delivered at install time (see README) and survives deploys.
        networking.usePredictableInterfaceNames = false;
        networking.useDHCP = false;
        networking.useNetworkd = true;

        services.qemuGuest.enable = true;

        # Hybrid BIOS and EFI layout (disko's cloud-VM example). Check the disk
        # name with `lsblk` on the rented machine before installing.
        disko.devices.disk.main = {
          type = "disk";
          device = "/dev/vda";
          content = {
            type = "gpt";
            partitions = {
              boot = {
                size = "1M";
                type = "EF02";
              };
              ESP = {
                size = "512M";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  mountOptions = ["umask=0077"];
                };
              };
              root = {
                size = "100%";
                content = {
                  type = "filesystem";
                  format = "ext4";
                  mountpoint = "/";
                  mountOptions = ["noatime"];
                };
              };
            };
          };
        };

        boot.loader.grub = {
          efiSupport = true;
          efiInstallAsRemovable = true;
        };

        users.users.root.openssh.authorizedKeys.keyFiles = [./authorized_keys ../macos/ssh.pub ../pc/ssh.pub];
        users.users.f15u.openssh.authorizedKeys.keyFiles = [./authorized_keys ../macos/ssh.pub ../pc/ssh.pub ./authorized_keys_mobile];

        assertions = [
          {
            assertion = builtins.readFile ./authorized_keys != "";
            message = "modules/hosts/devbox/authorized_keys is empty: add your SSH public key, or the machine is unreachable after install.";
          }
        ];

        # Deploys run as root over the tailnet, so the agents running as f15u
        # never get a path to root.
        services.openssh.settings.PermitRootLogin = lib.mkForce "prohibit-password";

        # Only declared keys log in: f15u (and the agents running as it) cannot
        # add a persistent key via ~/.ssh/authorized_keys.
        services.openssh.authorizedKeysFiles = lib.mkForce ["/etc/ssh/authorized_keys.d/%u"];

        # A Nix trusted user can run root code through the daemon (post-build-hook),
        # and root reads /etc/opnix-token. Agents run as f15u, so f15u must not be
        # trusted, and wheel gives nothing here (the account has no password).
        nix.settings.trusted-users = lib.mkForce ["root"];
        users.users.f15u.extraGroups = lib.mkForce [];

        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [22];

        services.onepassword-secrets = {
          enable = true;
          secrets = {
            tailscaleAuthKey = {
              reference = "op://devbox/tailscale/password";
              path = "${secretsDir}/tailscale-auth-key";
            };
            claudeToken = {
              reference = "op://devbox/claude/password";
              path = "${secretsDir}/claude-token";
              owner = "f15u";
              mode = "0400";
            };
            gitSigningKey = {
              reference = "op://devbox/git-signing/private key?ssh-format=openssh";
              path = "${secretsDir}/git-signing-key";
              owner = "f15u";
              mode = "0400";
            };
            githubToken = {
              reference = "op://devbox/github/password";
              path = "${secretsDir}/github-token";
              owner = "f15u";
              mode = "0400";
            };
          };
        };

        services.tailscale = {
          authKeyFile = "${secretsDir}/tailscale-auth-key";
          extraUpFlags = ["--advertise-tags=tag:server"];
        };

        systemd.services.tailscaled-autoconnect = {
          after = ["opnix-secrets.service"];
          wants = ["opnix-secrets.service"];
        };
      })
      inputs.home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "bkp";
        home-manager.extraSpecialArgs = {inherit inputs;};

        home-manager.users.f15u.imports = [
          ({
            pkgs,
            config,
            ...
          }: let
            askpass = pkgs.writeShellScript "github-askpass" ''
              case "$1" in
                Username*) echo x-access-token ;;
                *) cat ${secretsDir}/github-token ;;
              esac
            '';
          in {
            home.username = "f15u";
            home.homeDirectory = "/home/f15u";
            home.stateVersion = "26.11";

            # no 1Password app on the server, so sign with a devbox-only key from opnix
            programs.git.signing = {
              key = pkgs.lib.mkForce "${secretsDir}/git-signing-key";
              signer = pkgs.lib.mkForce "${pkgs.openssh}/bin/ssh-keygen";
            };

            # trust only this host's key so other hosts never accept devbox signatures
            home.file.".ssh/allowed_signers".text = pkgs.lib.mkForce "${config.programs.git.settings.user.email} ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICm8jSJ/ffCn7guWzERAI8J1TTMwpVkiN63tl3ZC/ojl\n";

            programs.zsh.initContent = ''
              export CLAUDE_CODE_OAUTH_TOKEN="$(<${secretsDir}/claude-token)"
              export GH_TOKEN="$(<${secretsDir}/github-token)"
            '';

            systemd.user.services.dotfiles-clone = {
              Unit = {
                Description = "Clone dotfiles for ai-skills and claude settings";
                ConditionPathExists = "!%h/.dotfiles";
              };
              Service = {
                Type = "oneshot";
                Restart = "on-failure";
                RestartSec = 30;
                Environment = "GIT_ASKPASS=${askpass}";
                ExecStart = "${pkgs.git}/bin/git clone https://github.com/f15u/.dotfiles.git %h/.dotfiles";
              };
              Install.WantedBy = ["default.target"];
            };
          })
          homeModules.git
          homeModules.zsh
          homeModules.direnv
          homeModules.helix
          homeModules.lazygit
          homeModules.herdr-server
          homeModules.claude
          homeModules.claude-first-run
          {
            claude.trustedDirs = [
              "/home/f15u/.dotfiles"
              "/home/f15u/.herdr/worktrees/.dotfiles/remove-workflow"
              "/home/f15u/.herdr/worktrees/.dotfiles/effect-cinnamon"
              "/home/f15u/Project/audio-library"
              "/home/f15u/.herdr/worktrees/audio-library/grill-poc"
              "/home/f15u/Project/f15u.dev"
              "/home/f15u/.herdr/worktrees/f15u.dev/jj"
              "/home/f15u/OpenSource/cinnamon-ts"
              "/home/f15u/.herdr/worktrees/cinnamon-ts/setup-project"
            ];
          }
          homeModules.caveman
          homeModules.ai-skills
          homeModules.nix
        ];
      }
    ];
  };
}
