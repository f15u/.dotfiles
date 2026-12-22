{inputs, lib, ...}: {
  imports = [inputs.flake-parts.flakeModules.modules];

  options.flake.darwinConfigurations = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = {};
    description = "Instantiated nix-darwin configurations. Used by darwin-rebuild; flake-parts has no typed option for them.";
  };

  config = {
    systems = ["x86_64-linux" "aarch64-darwin"];

    perSystem = {pkgs, ...}: {
      formatter = pkgs.nixfmt;
    };
  };
}
