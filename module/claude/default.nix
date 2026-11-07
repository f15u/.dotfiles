{
  pkgs,
  inputs,
  ...
}: let
  # Bun preload that disables the agent_summary side-query (flamerix-ai gist).
  noAgentSummary = pkgs.fetchurl {
    url = "https://gist.githubusercontent.com/flamerix-ai/c3905705cc4205e5de3011fa2e74efce/raw/e02ed433d5f3504e8d5dc333c2ae818eb77f4c4c/no-agent-summary.js";
    hash = "sha256-+V34lqmYZT7obnMgrpoppUet1K3dUM9jFJHf+qYEC0A=";
  };
  claude-code = pkgs.symlinkJoin {
    name = "claude-code-no-agent-summary";
    paths = [inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/claude \
        --run 'export BUN_OPTIONS="''${BUN_OPTIONS:+$BUN_OPTIONS }--preload=${noAgentSummary}"'
    '';
  };
in {
  home.packages =
    [claude-code]
    ++ (with pkgs; [
      nodejs_24 # Needed for caveman claude's skill
      python3 # Needed for herdr's claude session hook
    ]);

  # Stable path for the statusLine command in claude-settings.json; tracks the
  # caveman flake input. The plugin hook leaves it alone when contents match.
  home.file.".claude/hooks/caveman-statusline.sh".source =
    "${inputs.caveman}/src/hooks/caveman-statusline.sh";

  # plannotator reads this at session start. It writes the file itself, so force
  # re-links it on switch.
  home.file.".plannotator/config.json" = {
    text = builtins.toJSON {inboxReminder = false;};
    force = true;
  };
}
