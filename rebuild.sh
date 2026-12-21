#!/usr/bin/env bash
# Apply ~/.dotfiles to this machine. Same command on every machine.
set -euo pipefail

case "$(uname -s)" in
  Darwin)
    sudo nix run nix-darwin -- switch --flake "$HOME/.dotfiles#mac"
    launchctl kickstart -k "gui/$(id -u)/com.apple.Dock.agent"
    ;;
  Linux)
    # First run: home-manager isn't installed yet, so run it from the flake's pin.
    target="$HOME/.dotfiles#$(whoami)@$(hostname -s)"
    if command -v home-manager >/dev/null 2>&1; then
      home-manager switch --flake "$target" -b backup
    else
      nix run home-manager/release-26.05 -- switch --flake "$target" -b backup
    fi
    ;;
  *) echo "rebuild.sh: unsupported OS $(uname -s)" >&2; exit 1 ;;
esac
