{inputs, ...}: {
  flake.modules.nixos.user = {pkgs, ...}: {
    imports = [inputs.self.modules.nixos.zsh];

    users.users.f15u = {
      isNormalUser = true;
      description = "Federico";
      extraGroups = ["wheel"];
      shell = pkgs.zsh;
    };
  };
}
