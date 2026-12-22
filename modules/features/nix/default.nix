{
  flake.modules.nixos.nix = {pkgs, ...}: {
    nix = {
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };

      optimise = {
        automatic = true;
        dates = "weekly";
      };

      settings = {
        auto-optimise-store = false;
        min-free = 5368709120; # 5GiB
        max-free = 21474836480; # 20GiB

        experimental-features = [
          "nix-command"
          "flakes"
        ];

        download-buffer-size = 536870912; # 512MB
        trusted-users = [
          "root"
          "f15u"
        ];
      };
    };

    nixpkgs.config.allowUnfree = true;

    environment.systemPackages = [pkgs.nixd];
  };

  flake.modules.darwin.nix = {pkgs, ...}: {
    determinateNix.customSettings.trusted-users = [
      "root"
      "f15u"
    ];

    nixpkgs.config.allowUnfree = true;

    environment.systemPackages = [pkgs.nixd];
  };

  flake.modules.homeManager.nix = {pkgs, ...}: {
    home.packages = with pkgs; [
      nil
      alejandra
      nixfmt
    ];
  };
}
