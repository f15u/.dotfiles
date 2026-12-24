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
    lib,
    pkgs,
    ...
  }: let
    repoDir = "${config.dotfiles.path}/modules/features/cinnamon";
    liveDir = "${config.home.homeDirectory}/.config/cinnamon/spices";
    stateDir = "${config.xdg.stateHome}/cinnamon-dconf";
    dconf = "${pkgs.dconf}/bin/dconf";
    pgrep = "${pkgs.procps}/bin/pgrep";
    tracked = ./dconf.ini;

    # dconf writes need a session bus; there is none at boot-time activation
    wrap = ''
      w() {
        if [ -n "''${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
          "$@"
        else
          ${pkgs.dbus}/bin/dbus-run-session --dbus-daemon=${pkgs.dbus}/bin/dbus-daemon "$@"
        fi
      }
    '';

    record = ''
      mkdir -p "${stateDir}"
      printf %s "$(${dconf} dump /org/cinnamon/)" | sha256sum | cut -d" " -f1 > "${stateDir}/applied"
    '';

    save = pkgs.writeShellScriptBin "cinnamon-save" ''
      set -eu
      ${dconf} dump /org/cinnamon/ > "${repoDir}/dconf.ini"
      ${record}
      echo "saved to ${repoDir}/dconf.ini; commit it"
    '';

    load = pkgs.writeShellScriptBin "cinnamon-load" ''
      set -eu
      if ${pgrep} -u "$(id -u)" -f cinnamon-session-binary >/dev/null; then
        echo "Cinnamon is running: stop it first (log out, run this from a TTY) or use a boot switch" >&2
        exit 1
      fi
      ${wrap}
      w ${dconf} reset -f /org/cinnamon/
      w ${dconf} load /org/cinnamon/ < "${repoDir}/dconf.ini"
      ${record}
    '';
  in {
    imports = [inputs.self.modules.homeManager.dotfiles];

    home.packages = [save load];

    xdg.configFile."cinnamon-monitors.xml" = {
      source = config.lib.file.mkOutOfStoreSymlink "${repoDir}/cinnamon-monitors.xml";
      force = true;
    };

    # Applet settings are written by Cinnamon at runtime. Link the directory
    # into the repo: the Settings window breaks file symlinks, not a directory
    # symlink.
    home.file.".config/cinnamon/spices".source = config.lib.file.mkOutOfStoreSymlink "${repoDir}/spices";

    # A real spices directory (first switch) must equal the repo copy; it is
    # then removed so the link can replace it. Otherwise abort.
    home.activation.cinnamonSpicesMigrate = lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      live="${liveDir}"
      if [ -d "$live" ] && [ ! -L "$live" ]; then
        if diff -r "$live" "${repoDir}/spices" >/dev/null 2>&1; then
          rm -rf "$live"
        else
          echo "cinnamon: $live differs from ${repoDir}/spices." >&2
          echo "Copy it into the repo (rsync -a --delete $live/ ${repoDir}/spices/), commit, then switch again." >&2
          exit 1
        fi
      fi
    '';

    # Live dconf vs the tracked dump. Loads only while Cinnamon is not running,
    # and never overwrites settings changed outside the repo.
    home.activation.cinnamonDconfGuard = lib.hm.dag.entryBefore ["writeBoundary"] ''
      ${wrap}
      live="$(${dconf} dump /org/cinnamon/)"
      want="$(cat ${tracked})"
      now="$(printf %s "$live" | sha256sum | cut -d" " -f1)"
      applied="$(cat "${stateDir}/applied" 2>/dev/null || true)"
      if [ -z "$live" ]; then
        w ${dconf} load /org/cinnamon/ < ${tracked}
      elif [ "$live" = "$want" ]; then
        :
      elif [ "$now" != "$applied" ]; then
        echo "cinnamon: live settings differ from the tracked dump and were changed outside the repo." >&2
        echo "Keep them: cinnamon-save (before the first successful switch: dconf dump /org/cinnamon/ > ${repoDir}/dconf.ini), commit, switch again. Discard them: cinnamon-load (first time: dconf reset -f /org/cinnamon/ with Cinnamon stopped). Diff (live vs tracked):" >&2
        diff <(printf %s "$live") <(printf %s "$want") >&2 || true
        exit 1
      elif ${pgrep} -u "$(id -u)" -f cinnamon-session-binary >/dev/null; then
        echo "cinnamon: the tracked dump changed and Cinnamon is running." >&2
        echo "Apply it with a boot switch (nixos-rebuild boot) and reboot." >&2
        exit 1
      else
        w ${dconf} reset -f /org/cinnamon/
        w ${dconf} load /org/cinnamon/ < ${tracked}
      fi
    '';

    # After home-manager applied its own dconf keys.
    home.activation.cinnamonDconfRecord = lib.hm.dag.entryAfter ["dconfSettings"] record;
  };
}
