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

  # plannotator reads this at session start. It writes the file itself, so force
  # re-links it on switch.
  home.file.".plannotator/config.json" = {
    text = builtins.toJSON {claudeCodeMod = false;};
    force = true;
  };
}
