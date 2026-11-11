#!/usr/bin/env bash
# Regenerates sources.json from the pinned `caveman` flake input.
# Run from anywhere after `nix flake update caveman`.
set -euo pipefail

root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
src=$(nix eval --raw --impure --expr "(builtins.getFlake \"$root\").inputs.caveman.outPath")
version=$(python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))["version"])' "$src/packages/cli/package.json")
binRelease=$(tr -d '[:space:]' <"$src/packages/cli/BINARY_RELEASE")

checksums=$(curl -fsSL "https://github.com/JuliusBrussee/caveman/releases/download/$binRelease/checksums.txt")
integrity=$(curl -fsSL "https://registry.npmjs.org/@caveman-ai/cli/$version" | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["dist"]["integrity"])')

CHECKSUMS=$checksums VERSION=$version BIN_RELEASE=$binRelease INTEGRITY=$integrity python3 -I - >"$(dirname "$0")/sources.json" <<'PY'
import base64, json, os

assets = {}
for line in os.environ["CHECKSUMS"].splitlines():
    digest, name = line.split()
    assets[name] = "sha256-" + base64.b64encode(bytes.fromhex(digest)).decode()

platforms = {
    "x86_64-linux": "linux_amd64",
    "aarch64-linux": "linux_arm64",
    "x86_64-darwin": "darwin_amd64",
    "aarch64-darwin": "darwin_arm64",
}
out = {
    "version": os.environ["VERSION"],
    "binRelease": os.environ["BIN_RELEASE"],
    "npmHash": os.environ["INTEGRITY"],
    "binaries": {
        system: {b: assets[f"caveman-{b}_{suffix}"] for b in ("engine", "proxy")}
        for system, suffix in platforms.items()
    },
}
print(json.dumps(out, indent=2))
PY
echo "sources.json -> $version ($binRelease)"
