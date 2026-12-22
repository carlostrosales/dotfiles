# atlas: Raspberry Pi 5 on Ubuntu, managed by standalone home-manager.
# Everything shared (agents, skills, guardrails, shell, git) comes from home.nix;
# this file only holds what a non-NixOS Linux box needs on top.
#
# System packages home-manager can't own (install once with apt):
#   sudo apt-get install -y zsh bubblewrap socat
#   - bubblewrap + socat: Claude Code's Linux sandbox. settings.json sets
#     sandbox.failIfUnavailable, so Claude refuses to start without them.
#
# Ubuntu 24.04+ AppArmor blocks bubblewrap's user namespaces ("loopback: Failed
# RTM_NEWADDR"). Allow it for bwrap only (permanent; don't disable the sysctl globally):
#   sudo tee /etc/apparmor.d/bwrap >/dev/null <<'EOF'
#   abi <abi/4.0>,
#   include <tunables/global>
#   profile bwrap /usr/bin/bwrap flags=(unconfined) {
#     userns,
#     include if exists <local/bwrap>
#   }
#   EOF
#   sudo apparmor_parser -r /etc/apparmor.d/bwrap
# The Nix claude-code wrapper runs its OWN bubblewrap from /nix/store, so allow that too
# (the glob survives bubblewrap updates):
#   sudo tee /etc/apparmor.d/bwrap-nix >/dev/null <<'EOF'
#   abi <abi/4.0>,
#   include <tunables/global>
#   profile bwrap-nix /nix/store/*-bubblewrap-*/bin/bwrap flags=(unconfined) {
#     userns,
#     include if exists <local/bwrap-nix>
#   }
#   EOF
#   sudo apparmor_parser -r /etc/apparmor.d/bwrap-nix
#
# Telemetry backend (Phase 9): Docker + otel-lgtm, exposed via Tailscale Serve.
#   Docker Engine comes from Docker's own apt repo (docker-ce, containerd.io,
#   docker-compose-plugin), already set up on atlas. Don't also install Ubuntu's
#   docker.io: its containerd conflicts with containerd.io.
#   (do NOT add carlos to the docker group: that is root-equivalent, and
#    agents run as carlos. Use sudo; Claude's settings deny `sudo *`.)
#   sudo docker compose -f ~/.dotfiles/hosts/atlas/otel/compose.yaml up -d
#   sudo tailscale serve --bg --tcp 4317 tcp://localhost:4317
#   sudo tailscale serve --bg --tcp 4318 tcp://localhost:4318
#   sudo tailscale serve --bg 3000     # Grafana at https://atlas.<tailnet>.ts.net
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
