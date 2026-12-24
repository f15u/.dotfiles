{
  # On darwin the app is installed by the nix-darwin module (read-only /Applications/Nix Apps), not here.
  flake.modules.darwin.ghostty = {pkgs, ...}: {
    environment.systemPackages = [pkgs.ghostty-bin];
  };

  flake.modules.homeManager.ghostty = {
    pkgs,
    lib,
    ...
  }: {
    programs.ghostty = {
      enable = true;
      package =
        if pkgs.stdenv.hostPlatform.isDarwin
        then null
        else pkgs.ghostty;

      settings = {
        font-family = "IoskeleyMonoTerm Nerd Font Mono";
        font-size = 13;

        # Slashed zero.
        font-feature = "zero";

        # Free Ctrl+Enter for herdr (pane zoom). Ghostty defaults this chord to
        # toggle_fullscreen; window fullscreen moves to Ctrl+Alt+Enter.
        keybind = [
          "ctrl+enter=unbind"
          "ctrl+alt+enter=toggle_fullscreen"
        ];

        # GitHub Dark Default (github-vscode-theme).
        background = "#0d1117";
        foreground = "#e6edf3";
        selection-background = "#264f78";
        selection-foreground = "#e6edf3";
        cursor-color = "#e6edf3";
        cursor-text = "#0d1117";

        palette = [
          "0=#484f58"
          "1=#ff7b72"
          "2=#3fb950"
          "3=#d29922"
          "4=#58a6ff"
          "5=#bc8cff"
          "6=#39c5cf"
          "7=#b1bac4"
          "8=#6e7681"
          "9=#ffa198"
          "10=#56d364"
          "11=#e3b341"
          "12=#79c0ff"
          "13=#d2a8ff"
          "14=#56d4dd"
          "15=#f0f6fc"
        ];
      };
    };

    # Packaged unit is Type=notify-reload; systemd checks for the SIGUSR2 handler
    # before Ghostty installs it and refuses startup. Ghostty owns BusName, so
    # Type=dbus signals readiness without the reload handshake.
    xdg.configFile."systemd/user/app-com.mitchellh.ghostty.service.d/type.conf" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      text = ''
        [Service]
        Type=dbus
      '';
    };
  };
}
