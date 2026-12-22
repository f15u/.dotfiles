{
  flake.modules.homeManager.lazygit = {
    programs.delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        navigate = true;
        side-by-side = true;
        line-numbers = true;
      };
    };

    programs.lazygit = {
      enable = true;
      settings = {
        os.editPreset = "helix";
        git.pagers = [
          {pager = "delta --dark --paging=never --side-by-side";}
        ];
      };
    };
  };
}
