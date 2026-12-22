{
  flake.modules.homeManager.dotfiles = {
    config,
    lib,
    ...
  }: {
    key = "dotfiles";

    options.dotfiles.path = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/.dotfiles";
      description = "Absolute path of this repo's checkout. Out-of-store symlinks point into it so edits land back in git.";
    };
  };
}
