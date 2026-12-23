{pkgs, ...}: {
  manual.manpages.enable = false;

  home = {
    username = "f15u";
    homeDirectory = "/home/f15u";

    packages = with pkgs;
      [
        spotify
        vesktop
        steam
      ];

    stateVersion = "25.05";
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "librewolf.desktop";
      "x-scheme-handler/http" = "librewolf.desktop";
      "x-scheme-handler/https" = "librewolf.desktop";
      "x-scheme-handler/about" = "librewolf.desktop";
      "x-scheme-handler/unknown" = "librewolf.desktop";
      "x-scheme-handler/discord" = "vesktop.desktop";
    };
  };
}
