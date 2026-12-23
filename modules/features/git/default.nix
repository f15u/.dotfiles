{
  flake.modules.homeManager.git = {
    config,
    pkgs,
    ...
  }: let
    email = "service+git@f15u.dev";
    signingKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGyvLH2zY8zasK88Y5jJ8kF/V11kDxScMGQ2SYbNVRFz";
    signer =
      if pkgs.stdenv.hostPlatform.isDarwin
      then "/Applications/1Password.app/Contents/MacOS/op-ssh-sign"
      else "/run/current-system/sw/bin/op-ssh-sign";
  in {
    programs.gh.enable = true;

    programs.git = {
      enable = true;
      lfs.enable = true;

      signing = {
        format = "ssh";
        key = signingKey;
        signer = signer;
        signByDefault = true;
      };

      settings = {
        user = {
          name = "Federico Biccheddu";
          inherit email;
        };

        gpg.ssh.allowedSignersFile = "${config.home.homeDirectory}/.ssh/allowed_signers";

        init.defaultBranch = "main";
        pull.ff = true;
        pull.rebase = true;
        rebase.autosquash = true;
        help.autoCorrect = "prompt";
      };
    };

    home.file.".ssh/allowed_signers".text = "${email} ${signingKey}\n";
  };
}
