#!/bin/sh
set -e
cd "$(dirname "$0")"
[ -e ~/.ssh/config.off ] && mv ~/.ssh/config.off ~/.ssh/config
rm -f ~/.ssh/devbox.pub
cp modules/hosts/devbox/authorized_keys ~/.ssh/devbox.pub
nix run .#deploy
rm -f ~/.ssh/devbox.pub
darwin-rebuild switch --flake .
ssh devbox true && echo OK
