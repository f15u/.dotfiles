{inputs, ...}: let
  darwinModules = inputs.self.modules.darwin;
  homeModules = inputs.self.modules.homeManager;
in {
  flake.darwinConfigurations.macos = inputs.nix-darwin.lib.darwinSystem {
    specialArgs = {inherit inputs;};

    modules = [
      inputs.determinate.darwinModules.default
      darwinModules.nix
      darwinModules.tailscale
      darwinModules."1password"
      darwinModules.librewolf
      darwinModules.ghostty
      darwinModules.vscodium
      {
        nixpkgs.hostPlatform = "aarch64-darwin";
        nixpkgs.overlays = [
          inputs.nix-vscode-extensions.overlays.default
          inputs.nur.overlays.default
        ];

        services.tailscale.extraSetFlags = ["--ssh"];

        networking.hostName = "macos";
        networking.localHostName = "macos";

        system.stateVersion = 6;
        system.primaryUser = "f15u";

        users.users.f15u = {
          name = "f15u";
          home = "/Users/f15u";
        };

        programs.zsh.enable = true;
      }
      inputs.home-manager.darwinModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "bkp";
        home-manager.extraSpecialArgs = {inherit inputs;};

        home-manager.users.f15u.imports = [
          {
            home.username = "f15u";
            home.homeDirectory = "/Users/f15u";
            home.stateVersion = "25.05";

            # GUI apps are installed only through nix-darwin (read-only /Applications/Nix Apps),
            # so no updater can replace them; an app placed in home.packages is not installed.
            targets.darwin.linkApps.enable = false;
            targets.darwin.copyApps.enable = false;
          }
          homeModules.git
          homeModules.zsh
          homeModules.direnv
          homeModules.helix
          homeModules.lazygit
          homeModules.fonts
          homeModules.claude
          homeModules.caveman
          homeModules.ai-skills
          homeModules.ghostty
          homeModules.herdr
          homeModules.ssh-client
          {programs.ssh.agentKeyItem = "macos";}
          homeModules.vscodium
          homeModules.librewolf
          homeModules.mutagen
          homeModules.nix
        ];
      }
    ];
  };
}
