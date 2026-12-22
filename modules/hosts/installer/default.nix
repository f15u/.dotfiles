{inputs, ...}: {
  flake.nixosConfigurations.installer = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
      {
        users.users.root.openssh.authorizedKeys.keyFiles = [../devbox/authorized_keys];
        services.openssh.enable = true;
        networking.hostName = "installer";
        system.stateVersion = "26.11";
      }
    ];
  };
}
