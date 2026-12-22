{moduleWithSystem, ...}: {
  flake.modules.homeManager.claude = {
    pkgs,
    inputs,
    ...
  }: {
    home.packages =
      (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
        claude-code
        plannotator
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
  };

  # /etc is the only place Claude reads managed settings but never writes them.
  # A read-only ~/.claude/settings.json hits data-loss bug claude-code#88307, and
  # home-manager cannot own /etc, so this is NixOS, not the HM module above.
  flake.modules.nixos.claude = moduleWithSystem ({config, ...}: {
    inputs,
    pkgs,
    ...
  }: let
    plannotator = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.plannotator;
  in {
    environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
      disableRemoteControl = true;
      includeCoAuthoredBy = false;

      # "" hides the commit/PR attribution; sessionUrl drops the session link.
      attribution = {
        commit = "";
        pr = "";
        sessionUrl = false;
      };

      # Stable policy. Claude never writes /etc, so these survive the atomic-write
      # bug that read-only ~/.claude/settings.json triggers. Volatile/UI-mutated
      # keys (model, effortLevel, theme, plugins) stay in the writable user file.
      skipAutoPermissionPrompt = true;
      spinnerTipsEnabled = false;
      promptSuggestionEnabled = false;
      awaySummaryEnabled = false;
      preferredNotifChannel = "notifications_disabled";
      fileCheckpointingEnabled = false;
      terminalProgressBarEnabled = false;
      autoConnectIde = false;
      worktree.baseRef = "fresh";

      # plannotator is a mod. Claude Code treats a mod as the organization's only when
      # managed settings enable it from a directory marketplace at an absolute path
      # and the marketplace lists it by relative path. Only then does it run ahead of
      # the built-in guard (cc-plugin-sec-default), which otherwise skips its
      # classic.* and prompt.context hooks. The store path is read-only and pinned
      # to the same release as the plannotator binary.
      extraKnownMarketplaces.plannotator.source = {
        source = "directory";
        path = "${plannotator.src}";
      };
      enabledPlugins."plannotator@plannotator" = true;

      # caveman: store path of the pinned flake input (flake.lock), same pattern.
      extraKnownMarketplaces.caveman.source = {
        source = "directory";
        path = "${inputs.caveman}";
      };
      enabledPlugins."caveman@caveman" = true;

      extraKnownMarketplaces.foldkit.source = {
        source = "directory";
        path = "${inputs.foldkit}";
      };
      enabledPlugins."foldkit-skills@foldkit" = true;

      permissions = let
        mutating = [
          "create" "edit" "comment" "merge" "close" "reopen" "review" "delete" "ready"
          "lock" "unlock" "transfer" "rename" "archive" "unarchive" "fork" "sync"
          "set" "add" "remove" "run" "rerun" "cancel" "enable" "disable" "develop"
          "update-branch" "install" "upgrade" "login" "logout" "refresh" "import"
        ];
        apiWriteFlags = ["-X" "--method" "-f" "-F" "--field" "--raw-field" "--input"];
      in {
        allow = [
          "Bash(gh * view*)" "Bash(gh * list*)" "Bash(gh * status*)" "Bash(gh * diff*)"
          "Bash(gh * checks*)" "Bash(gh search:*)" "Bash(gh api:*)"
        ];
        # ask beats allow, so mutating gh calls always prompt.
        ask =
          map (v: "Bash(gh * ${v}*)") mutating
          ++ map (f: "Bash(gh api* ${f}*)") apiWriteFlags;
      };

      hooks = {
        SessionStart = [
          {
            matcher = "*";
            hooks = [
              {
                type = "command";
                command = "bash '/home/f15u/.claude/hooks/herdr-agent-state.sh' session";
                timeout = 10;
              }
            ];
          }
        ];
        # Reroutes noisy Bash output through `caveman shrink` (recoverable).
        PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = "${config.packages.caveman-cli}/bin/caveman shrink-hook";
              }
            ];
          }
        ];
      };

      env = {
        CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
        DISABLE_TELEMETRY = "1";
        DO_NOT_TRACK = "1";
        DISABLE_GROWTHBOOK = "1";
        DISABLE_ERROR_REPORTING = "1";
        DISABLE_AUTOUPDATER = "1";
        DISABLE_FEEDBACK_COMMAND = "1";
        CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
        CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL = "1";
        DISABLE_BUG_COMMAND = "1";
        DISABLE_NON_ESSENTIAL_MODEL_CALLS = "1";
        CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES = "1";
      };
    };
  });
}
