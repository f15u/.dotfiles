{inputs, ...}: let
  nixosModules = inputs.self.modules.nixos;
  homeModules = inputs.self.modules.homeManager;
in {
  flake.nixosConfigurations.pc = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};

    modules = [
      ./_configuration.nix
      nixosModules."1password"
      nixosModules.pipewire
      nixosModules.blocky
      nixosModules.tailscale
      nixosModules.ssh-server
      nixosModules.power
      nixosModules.vnc
      nixosModules.claude
      nixosModules.cinnamon
      nixosModules.nix
      nixosModules.tuning
      nixosModules.locale
      nixosModules.nix-ld
      nixosModules.user
      nixosModules.nvidia
      nixosModules.steam
      inputs.determinate.nixosModules.default
      inputs.nur.modules.nixos.default
      {
        nixpkgs.hostPlatform = "x86_64-linux";

        services.tailscale.extraSetFlags = [
          "--ssh"
          "--accept-dns=false"
        ];

        networking.search = ["tail1f4295.ts.net"];
        networking.firewall.trustedInterfaces = ["tailscale0"];

        nixpkgs.overlays = [
          inputs.nix-vscode-extensions.overlays.default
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
          ./_home.nix
          homeModules.git
          homeModules.zsh
          homeModules.direnv
          homeModules.vscodium
          homeModules.helix
          homeModules.lazygit
          homeModules.herdr
          homeModules.librewolf
          homeModules.mutagen
          homeModules.claude
          homeModules.caveman
          homeModules.ai-skills
          homeModules.cinnamon
          homeModules.nix
          homeModules.fonts
          homeModules.ssh-client
          {programs.ssh.devboxKey = ./ssh.pub;}
          homeModules.ghostty
          homeModules.power
        ];
      }
    ];
  };
}
