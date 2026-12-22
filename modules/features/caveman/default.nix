{
  flake.modules.homeManager.caveman = {pkgs, ...}: {
    # Companion binaries (caveman-engine, caveman-proxy) ship in the same package
    # so PATH lookups from the shrink hook resolve them.
    home.packages = [pkgs.caveman-cli];
  };
}
