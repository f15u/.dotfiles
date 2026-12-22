# Prebuilt upstream artifacts, no compilation. Pins live in sources.json,
# regenerated from the `caveman` flake input by ./update.sh.
{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  nodejs_24,
}: let
  sources = lib.importJSON ./sources.json;
  inherit (sources) version binRelease;

  platforms = {
    x86_64-linux = "linux_amd64";
    aarch64-linux = "linux_arm64";
    x86_64-darwin = "darwin_amd64";
    aarch64-darwin = "darwin_arm64";
  };
  system = stdenv.hostPlatform.system;
  hashes = sources.binaries.${system} or (throw "caveman: unsupported system ${system}");

  binary = name:
    fetchurl {
      url = "https://github.com/JuliusBrussee/caveman/releases/download/${binRelease}/caveman-${name}_${platforms.${system}}";
      hash = hashes.${name};
    };
in
  stdenv.mkDerivation {
    pname = "caveman";
    inherit version;

    src = fetchurl {
      url = "https://registry.npmjs.org/@caveman-ai/cli/-/cli-${version}.tgz";
      hash = sources.npmHash;
    };
    sourceRoot = "package";

    nativeBuildInputs = [makeWrapper];

    dontConfigure = true;
    dontBuild = true;
    # Stripping or patching would invalidate the upstream Mach-O signature.
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      grep -q '"${binRelease}"' dist/binaries.generated.js \
        || { echo "CLI ${version} expects a different binary release than ${binRelease}"; exit 1; }
      mkdir -p $out/lib/caveman $out/bin
      cp -r dist package.json $out/lib/caveman/
      install -Dm755 ${binary "engine"} $out/bin/caveman-engine
      install -Dm755 ${binary "proxy"} $out/bin/caveman-proxy
      makeWrapper ${lib.getExe nodejs_24} $out/bin/caveman \
        --add-flags $out/lib/caveman/dist/index.js \
        --set-default CAVEMAN_ENGINE_BIN $out/bin/caveman-engine \
        --set-default CAVEMAN_PROXY_BIN $out/bin/caveman-proxy
      ln -s caveman $out/bin/cave
      runHook postInstall
    '';

    meta = {
      description = "Caveman CLI: recoverable local context compression for coding agents";
      homepage = "https://github.com/JuliusBrussee/caveman";
      license = lib.licenses.asl20;
      mainProgram = "caveman";
      platforms = builtins.attrNames platforms;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
