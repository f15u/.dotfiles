{
  flake.modules.nixos."1password" = {
    security.polkit.enable = true;

    programs._1password.enable = true;

    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = ["f15u"];
    };

    environment.etc = {
      "xdg/autostart/1password.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=1Password
        Exec=1password --silent
        Icon=1password
        X-GNOME-Autostart-enabled=true
      '';

      "1password/custom_allowed_browsers" = {
        text = ''
          librewolf
          librewolf-unwrapped
        '';
        mode = "0755";
      };
    };
  };

  flake.modules.darwin."1password" = {
    programs._1password.enable = true;
    programs._1password-gui.enable = true;
  };
}
