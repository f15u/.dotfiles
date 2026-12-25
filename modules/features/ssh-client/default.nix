{
  flake.modules.homeManager.ssh-client = {
    config,
    lib,
    pkgs,
    ...
  }: {
    options.programs.ssh.devboxKey = lib.mkOption {
      type = lib.types.path;
      description = "Public key this host offers to devbox; the private half stays in the 1Password agent.";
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
            IdentityFile = "~/.ssh/devbox.pub";
            IdentitiesOnly = "yes";
          };
        };
      };

      home.file.".ssh/devbox.pub".source = config.programs.ssh.devboxKey;

      xdg.configFile."1Password/ssh/agent.toml".text = ''
        [[ssh-keys]]
        vault = "Personal"

        [[ssh-keys]]
        vault = "devbox"
      '';
    };
  };
}
