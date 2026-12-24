{
  perSystem = {
    lib,
    pkgs,
    ...
  }: {
    apps.deploy = {
      type = "app";
      program = lib.getExe (pkgs.writeShellApplication {
        name = "deploy";
        runtimeInputs = [pkgs.nixos-rebuild-ng pkgs.openssh];
        text = ''
          host="''${1:-devbox}"
          flake="''${FLAKE:-.}"
          target="root@$host"

          run() {
            nixos-rebuild "$1" --no-reexec --flake "$flake#$host" --build-host "$target" --target-host "$target"
          }

          ssh "f15u@$host" 'git -C ~/.dotfiles pull --ff-only'

          run test
          run switch
        '';
      });
    };
  };
}
