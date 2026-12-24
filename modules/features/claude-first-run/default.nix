{
  flake.modules.homeManager.claude-first-run = {
    config,
    lib,
    pkgs,
    ...
  }: {
    options.claude.trustedDirs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Directories whose workspace-trust dialog is pre-accepted in ~/.claude.json.";
    };

    # ~/.claude.json is app state Claude rewrites itself, so it cannot be a
    # symlink. Merge only the keys that gate the first-run wizard and the
    # per-folder trust prompt; everything else in the file is left alone.
    config.home.activation.claudeFirstRun = lib.hm.dag.entryAfter ["writeBoundary"] ''
      f="${config.home.homeDirectory}/.claude.json"
      [ -f "$f" ] || { umask 077; echo '{}' > "$f"; }
      tmp="$(mktemp)"
      ${pkgs.jq}/bin/jq --argjson dirs '${builtins.toJSON config.claude.trustedDirs}' \
        '.hasCompletedOnboarding = true
         | reduce $dirs[] as $d (.; .projects[$d].hasTrustDialogAccepted = true)' \
        "$f" > "$tmp"
      run install -m 600 "$tmp" "$f"
      rm -f "$tmp"
    '';
  };
}
