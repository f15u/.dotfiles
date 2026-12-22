{inputs, ...}: let
  nixosModules = inputs.self.modules.nixos;
  homeModules = inputs.self.modules.homeManager;
in {
  flake.nixosConfigurations.nixos = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};

    modules = [
      ./pc/_configuration.nix
      nixosModules."1password"
      nixosModules.pipewire
      nixosModules.blocky
      nixosModules.tailscale
      nixosModules.power
      nixosModules.vnc
      inputs.determinate.nixosModules.default
      inputs.nur.modules.nixos.default
      {
        nixpkgs.hostPlatform = "x86_64-linux";
        nixpkgs.overlays = [
          inputs.nix-vscode-extensions.overlays.default
          (final: _: {
            caveman-cli = let
              pinned = (final.lib.importJSON ../../module/caveman/sources.json).version;
              tracked = (final.lib.importJSON "${inputs.caveman}/packages/cli/package.json").version;
            in
              final.lib.warnIf (pinned != tracked)
              "caveman-cli pinned at ${pinned} but flake input is ${tracked}: run module/caveman/update.sh"
              (final.callPackage ../../module/caveman/package.nix {});
          })
        ];
      }
      inputs.home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.overwriteBackup = true;
        home-manager.backupFileExtension = "bkp";
        home-manager.extraSpecialArgs = {inherit inputs;};

        home-manager.users.f15u.imports = [
          ./pc/_home.nix
          homeModules.power
        ];
      }
    ];
  };
}
