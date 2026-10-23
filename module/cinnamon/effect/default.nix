# effect-cinnamon home-manager module.
# Daemon (Effect, Node) as a user service + thin GJS applet deployed
# read-only into the user Cinnamon applets dir. Cinnamon only reads
# applet sources; mutable state lives in dconf + the daemon socket.
{
  config,
  pkgs,
  lib,
  ...
}: let
  effect-cinnamon = pkgs.callPackage ./package.nix {};

  titleDir = "cinnamon/applets/effect-window-title@f15u";
in {
  home.packages = [effect-cinnamon];

  xdg.dataFile."${titleDir}/applet.js".source = ./applet + "/effect-window-title@f15u/applet.js";
  xdg.dataFile."${titleDir}/metadata.json".source = ./applet + "/effect-window-title@f15u/metadata.json";
  xdg.dataFile."${titleDir}/settings-schema.json".source = ./applet + "/effect-window-title@f15u/settings-schema.json";

  # Boot fallback. Shims push live Cinnamon settings over the socket
  # on connect/change, which then win until daemon restart.
  xdg.configFile."effect-cinnamon/settings.json".source = ./settings/settings.json;

  systemd.user.services.effect-cinnamon-daemon = {
    Unit = {
      Description = "effect-cinnamon cornerbar daemon";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${effect-cinnamon}/bin/effect-cinnamon-daemon";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
