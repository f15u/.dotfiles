{
  flake.modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "client";
    };
  };

  flake.modules.darwin.tailscale = {
    config,
    lib,
    ...
  }: let
    cfg = config.services.tailscale;
    tailscale = lib.getExe' cfg.package "tailscale";
  in {
    # nix-darwin has no equivalent of the NixOS option; same name and meaning.
    options.services.tailscale.extraSetFlags = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Arguments for `tailscale set`, applied at every boot.";
    };

    config = lib.mkMerge [
      {services.tailscale.enable = true;}
      (lib.mkIf (cfg.extraSetFlags != []) {
        # tailscaled starts in parallel, so retry until its socket answers.
        launchd.daemons.tailscale-set = {
          script = ''
            for _ in $(seq 120); do
              ${tailscale} set ${lib.escapeShellArgs cfg.extraSetFlags} && exit 0
              sleep 5
            done
            exit 1
          '';
          serviceConfig = {
            Label = "com.tailscale.tailscale-set";
            RunAtLoad = true;
          };
        };
      })
    ];
  };
}
