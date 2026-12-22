{
  flake.modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "client";
    };
  };

  flake.modules.darwin.tailscale = {
    services.tailscale.enable = true;
  };
}
