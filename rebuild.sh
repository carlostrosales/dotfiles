#!/usr/bin/env bash
set -euo pipefail

sudo nix run nix-darwin -- switch --flake "$HOME/.dotfiles#mac"

launchctl kickstart -k gui/$(id -u)/com.apple.Dock.agent
