{inputs, ...}: {
  flake.modules.nixos.cinnamon = {
    pkgs,
    lib,
    ...
  }: {
    environment.cinnamon.excludePackages = [
      pkgs.celluloid
    ];

    services.xserver.enable = true;
    services.xserver.displayManager.lightdm.enable = true;
    services.xserver.desktopManager.cinnamon.enable = true;

    services.gnome.gnome-online-accounts.enable = true;

    # Enable xdg desktop portal for screensharing
    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;

      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
      ];
    };

    environment.systemPackages = [pkgs.xclip];

    # ── Multi-monitor taskbar: per-monitor windows ──────────────────────
    #
    # Cinnamon's Grouped Window List applet supports showing only
    # windows from the current monitor OUT OF THE BOX.  No patching,
    # no third-party applets needed.
    #
    # Quick interactive setup (1 min):
    #   1. Right-click panel → "Panel Settings" → "Add new panel"
    #      Pick the second monitor; a new empty panel appears.
    #   2. Right-click the new panel → "Add applets" →
    #      add "Grouped Window List".
    #   3. Right-click any app icon in the grouped window list →
    #      "Applet preferences" → "Show windows from other monitors"
    #      → "Only from monitors without a window list"  ← DEFAULT
    #
    # That's it.  Each monitor's taskbar now shows only windows on
    # that monitor.  Windows moved to the other monitor disappear
    # from the first monitor's taskbar automatically.
    #
    # Declarative equivalent (dconf) – see home.nix.
    #
    # ── Alt-Tab per-monitor (bonus) ─────────────────────────────────────
    # Cinnamon Settings → Windows → Alt-Tab → enable
    # "Show windows from current monitor" for per-monitor alt-tab.
    #
  };

  flake.modules.homeManager.cinnamon = {
    config,
    ...
  }: let
    # Out-of-store symlink -> repo working tree (same pattern as ai-skills).
    # Cinnamon/Muffin reads ~/.config/cinnamon-monitors.xml through the link,
    # so the pinned layout stays git-tracked.
    #
    # Layout:
    #   DP-0  3440x1440  TOP     at 0,0
    #   DP-2  1920x1080  PRIMARY, BOTTOM at 760,1440   # 760 = (3440-1920)/2
    #
    # Read path is reliable. GUI display changes write with a backup rename,
    # which replaces the symlink with a plain file (edits go to ~/.config,
    # not the repo); rerun `switch` to restore the link.
    repoDir = "${config.dotfiles.path}/modules/features/cinnamon";
  in {
    imports = [inputs.self.modules.homeManager.dotfiles];

    xdg.configFile."cinnamon-monitors.xml" = {
      source = config.lib.file.mkOutOfStoreSymlink "${repoDir}/cinnamon-monitors.xml";
      force = true;
    };
  };
}
