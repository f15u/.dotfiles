# Standalone package for `nix build .#effect-cinnamon`.
# Shared by the home-manager module (./default.nix) via callPackage.
{
  lib,
  buildNpmPackage,
  makeWrapper,
  nodejs,
}: let
  src = lib.cleanSourceWith {
    src = ./.;
    filter = path: type: let
      base = baseNameOf (toString path);
    in
      base != "node_modules" && base != "dist" && base != "result";
  };
in
  buildNpmPackage {
    pname = "effect-cinnamon";
    version = "0.1.0";
    inherit src;

    npmDepsHash = "sha256-VYs1uDndLM4sbFIQCcQEZujgOaX2C0LVb7zq5llmgQw=";

    nativeBuildInputs = [makeWrapper];

    postInstall = ''
      makeWrapper ${lib.getExe nodejs} $out/bin/effect-cinnamon-daemon \
        --add-flags "$out/lib/node_modules/effect-cinnamon/dist/main.js"
    '';

    meta = with lib; {
      description = "Cinnamon desktop behavior owned by Effect (cornerbar daemon)";
      license = licenses.mit;
      platforms = ["x86_64-linux"];
      mainProgram = "effect-cinnamon-daemon";
    };
  }
