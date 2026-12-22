{
  flake.modules.nixos.nvidia = {config, ...}: {
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    # Enable NVIDIA drivers
    services.xserver.videoDrivers = ["nvidia"];
    hardware.nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      powerManagement.finegrained = false;
      open = true; # Use open kernel modules (Turing+ supported)
      nvidiaPersistenced = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
  };
}
