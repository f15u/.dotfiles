{inputs, ...}: {
  flake.modules.nixos.herdr-server = {
    users.users.f15u.linger = true;
  };

  flake.modules.homeManager.herdr-server = {
    config,
    pkgs,
    ...
  }: let
    herdr = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.herdr;
  in {
    home.packages = [herdr];

    xdg.configFile."herdr/config.toml".source = ../herdr/config.toml;

    systemd.user.services.herdr = {
      Unit.Description = "herdr headless server";
      Service = {
        ExecStart = "${herdr}/bin/herdr server";
        Restart = "on-failure";
        Environment = [
          "PATH=${config.home.profileDirectory}/bin:/run/wrappers/bin:/run/current-system/sw/bin"
        ];
      };
      Install.WantedBy = ["default.target"];
    };
  };
}
