{
  flake.modules.homeManager.ssh-client = {
    config,
    lib,
    pkgs,
    ...
  }: {
    options.programs.ssh.agentKeyItem = lib.mkOption {
      type = lib.types.str;
      description = "1Password item (vault Work) holding this host's own SSH key, offered to the server first.";
    };

    config = {
      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;

        settings = {
          "*".IdentityAgent =
            if pkgs.stdenv.hostPlatform.isDarwin
            then ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"''
            else "~/.1password/agent.sock";

          devbox = {
            HostName = "devbox";
            User = "f15u";
            ProxyCommand = "tailscale nc %h %p";
          };
        };
      };

      # Fallback entries stay until every host is confirmed logging in with its own key.
      xdg.configFile."1Password/ssh/agent.toml".text = ''
        [[ssh-keys]]
        item = "${config.programs.ssh.agentKeyItem}"
        vault = "Work"

        [[ssh-keys]]
        vault = "Personal"

        [[ssh-keys]]
        vault = "devbox"
      '';
    };
  };
}
