{
  pkgs,
  inputs,
  ...
}: {
  home.packages =
    (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      claude-code
    ])
    ++ (with pkgs; [
      nodejs_24 # Needed for caveman claude's skill
      python3 # Needed for herdr's claude session hook
    ]);

  # Stable path for the statusLine command in claude-settings.json; tracks the
  # caveman flake input. The plugin hook leaves it alone when contents match.
  home.file.".claude/hooks/caveman-statusline.sh".source =
    "${inputs.caveman}/src/hooks/caveman-statusline.sh";

  home.file.".claude/hooks/statusline.sh" = {
    source = ./statusline.sh;
    executable = true;
  };
  home.file.".claude/hooks/statusline-info.js".source = ./statusline-info.js;

  # plannotator reads this at session start. It writes the file itself, so force
  # re-links it on switch.
  home.file.".plannotator/config.json" = {
    text = builtins.toJSON {inboxReminder = false;};
    force = true;
  };
}
