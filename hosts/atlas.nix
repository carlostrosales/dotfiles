# atlas: Raspberry Pi 5 on Ubuntu, managed by standalone home-manager.
# Everything shared (agents, skills, guardrails, shell, git) comes from home.nix;
# this file only holds what a non-NixOS Linux box needs on top.
#
# System packages home-manager can't own (install once with apt):
#   sudo apt-get install -y zsh bubblewrap socat
#   - bubblewrap + socat: Claude Code's Linux sandbox. settings.json sets
#     sandbox.failIfUnavailable, so Claude refuses to start without them.
{ config, lib, pkgs, ... }:

{
  # Fit in with a regular distro: XDG paths, desktop entries, locale.
  targets.genericLinux.enable = true;

  # Puts the `home-manager` command on PATH, pinned to this flake's version.
  programs.home-manager.enable = true;

  # Make sure Nix itself is on PATH even if the distro's zshrc doesn't source it.
  programs.zsh.envExtra = ''
    if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
      . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    fi
  '';
}
