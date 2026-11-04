{pkgs, ...}: let
  toml = pkgs.formats.toml {};
in {
  xdg.configFile."herdr/config.toml" = {
    force = true;
    source = toml.generate "herdr-config.toml" {
      onboarding = false;

      keys = {
        # Ghostty's Ctrl+Enter fullscreen chord is unbound so herdr sees it.
        zoom = ["prefix+z" "ctrl+enter"];
        command = [
          {
            key = "prefix+alt+g";
            type = "popup";
            command = "lazygit";
            description = "lazygit review";
            width = "90%";
            height = "90%";
          }
        ];
      };

      theme = {
        name = "one-dark";
        auto_switch = false;
      };

      ui = {
        status_indicators = "symbols";
        show_agent_labels_on_pane_borders = true;
        sound.enabled = false;
      };

      worktrees.directory = "~/.herdr/worktrees";
    };
  };
}
