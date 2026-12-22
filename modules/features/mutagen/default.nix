{
  flake.modules.homeManager.mutagen = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.mutagen;
    mutagen = "${pkgs.mutagen}/bin/mutagen";
    stateDir = "${config.xdg.stateHome}/mutagen-nix";

    reconcile = name: p: let
      hash = builtins.hashString "sha256" (builtins.toJSON p);
      ignores = lib.concatMapStringsSep " " (i: "--ignore ${lib.escapeShellArg i}") p.ignore;
    in ''
      if [ "$(cat "${stateDir}/${name}" 2>/dev/null)" != "${hash}" ] || ! ${mutagen} sync list ${lib.escapeShellArg name} >/dev/null 2>&1; then
        ${mutagen} sync terminate ${lib.escapeShellArg name} >/dev/null 2>&1 || true
        if ${mutagen} sync create --name ${lib.escapeShellArg name} ${ignores} ${lib.escapeShellArg p.local} ${lib.escapeShellArg "${p.host}:${p.remote}"}; then
          echo "${hash}" > "${stateDir}/${name}"
        else
          echo "mutagen: could not create session ${name}; rerun the switch when ${p.host} is reachable" >&2
        fi
      fi
    '';
  in {
    options.mutagen.projects = lib.mkOption {
      default = {};
      description = "Two-way syncs between a local directory and a directory on a remote host.";
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          local = lib.mkOption {
            type = lib.types.str;
            description = "Absolute local path.";
          };
          remote = lib.mkOption {
            type = lib.types.str;
            description = "Path on the remote host.";
          };
          host = lib.mkOption {
            type = lib.types.str;
            default = "devbox";
            description = "SSH host, as defined in the ssh client config.";
          };
          ignore = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = ["node_modules"];
            description = "Mutagen ignore patterns.";
          };
        };
      });
    };

    config = lib.mkIf (cfg.projects != {}) {
      home.packages = [pkgs.mutagen];

      systemd.user.services.mutagen = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        Unit.Description = "Mutagen daemon";
        Service = {
          ExecStart = "${mutagen} daemon run";
          Restart = "on-failure";
          Environment = ["PATH=${lib.makeBinPath [pkgs.openssh]}:/run/current-system/sw/bin"];
        };
        Install.WantedBy = ["default.target"];
      };

      launchd.agents.mutagen = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        enable = true;
        config = {
          ProgramArguments = [mutagen "daemon" "run"];
          KeepAlive = true;
          RunAtLoad = true;
          EnvironmentVariables.PATH = "/usr/bin:/bin:/run/current-system/sw/bin:${lib.makeBinPath [pkgs.openssh]}";
        };
      };

      home.activation.mutagenSessions = lib.hm.dag.entryAfter ["writeBoundary"] ''
        mkdir -p "${stateDir}"
        export PATH="${lib.makeBinPath [pkgs.openssh]}:/run/current-system/sw/bin:$PATH"
        ${lib.concatStringsSep "\n" (lib.mapAttrsToList reconcile cfg.projects)}
      '';
    };
  };
}
