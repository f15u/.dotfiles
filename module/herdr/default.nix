{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  repoDir = "${config.home.homeDirectory}/.dotfiles/module/herdr";
in {
  home.packages = [inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.herdr];

  # Single-hop symlink into the repo working tree so herdr (UI edits, atomic
  # tmp+rename writes) lands back in git. Same approach as claude-settings.json.
  home.activation.herdrConfigLink = lib.hm.dag.entryAfter ["linkGeneration"] ''
    run mkdir -p "${config.xdg.configHome}/herdr"
    run ln -sfn "${repoDir}/config.toml" "${config.xdg.configHome}/herdr/config.toml"
  '';
}
