#!/usr/bin/env bash
# Regenerates sources.json from the pinned `caveman` flake input.
# Run from anywhere after `nix flake update caveman`.
set -euo pipefail

root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
src=$(nix eval --raw --impure --expr "(builtins.getFlake \"$root\").inputs.caveman.outPath")
version=$(node -p 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).version' "$src/packages/cli/package.json")
binRelease=$(tr -d '[:space:]' <"$src/packages/cli/BINARY_RELEASE")

checksums=$(curl -fsSL "https://github.com/JuliusBrussee/caveman/releases/download/$binRelease/checksums.txt")
integrity=$(curl -fsSL "https://registry.npmjs.org/@caveman-ai/cli/$version" | node -p 'JSON.parse(require("fs").readFileSync(0, "utf8")).dist.integrity')

CHECKSUMS=$checksums VERSION=$version BIN_RELEASE=$binRelease INTEGRITY=$integrity node - >"$(dirname "$0")/sources.json" <<'JS'
const assets = {};
for (const line of process.env.CHECKSUMS.split("\n")) {
  const [digest, name] = line.trim().split(/\s+/);
  if (name) assets[name] = "sha256-" + Buffer.from(digest, "hex").toString("base64");
}

const platforms = {
  "x86_64-linux": "linux_amd64",
  "aarch64-linux": "linux_arm64",
  "x86_64-darwin": "darwin_amd64",
  "aarch64-darwin": "darwin_arm64",
};
const binaries = {};
for (const [system, suffix] of Object.entries(platforms)) {
  binaries[system] = {};
  for (const b of ["engine", "proxy"]) {
    const hash = assets[`caveman-${b}_${suffix}`];
    if (!hash) throw new Error(`missing checksum: caveman-${b}_${suffix}`);
    binaries[system][b] = hash;
  }
}
console.log(JSON.stringify({
  version: process.env.VERSION,
  binRelease: process.env.BIN_RELEASE,
  npmHash: process.env.INTEGRITY,
  binaries,
}, null, 2));
JS
echo "sources.json -> $version ($binRelease)"
