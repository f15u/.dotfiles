{inputs, ...}: {
  flake.modules.homeManager.fonts = {pkgs, ...}: let
    # Unzip a Nerd Font release zip into a font package.
    mkFont = name: src:
      pkgs.runCommand name {} ''
        mkdir -p $out/share/fonts/truetype
        ${pkgs.unzip}/bin/unzip -j ${src} '*.ttf' -d $out/share/fonts/truetype
      '';

    ioskeley-mono = mkFont "ioskeley-mono-nerd-font" inputs.ioskeley-mono;
    ioskeley-mono-term = mkFont "ioskeley-mono-term-nerd-font" inputs.ioskeley-mono-term;
  in {
    home.packages = [
      pkgs.nerd-fonts.commit-mono
      ioskeley-mono
      ioskeley-mono-term
    ];
  };
}
