#!/usr/bin/env bash
input=$(cat)
badge=$(printf '%s' "$input" | bash "$HOME/.claude/hooks/caveman-statusline.sh")
info=$(printf '%s' "$input" | node "$HOME/.claude/hooks/statusline-info.js")
printf '%s' "${badge:+$badge }$info"
