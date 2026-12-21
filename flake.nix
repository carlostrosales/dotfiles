{
  description = "dotfiles";

  inputs = {
    # Use `github:NixOS/nixpkgs/nixpkgs-26.05-darwin` to use Nixpkgs 26.05.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # Use `github:nix-darwin/nix-darwin/nix-darwin-26.05` to use Nixpkgs 26.05.
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Linux machines (atlas, the Pi) use the NixOS release branch: the -darwin branch
    # above is only fully cached for macOS, so on aarch64-linux it would build from source.
    nixpkgs-linux.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Fast-moving tools (coding agents) come from unstable; everything else stays on 26.05.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Third-party agent skills, pinned to a commit in flake.lock.
    # Update with: nix flake update agent-skills
    agent-skills = {
      url = "github:addyosmani/agent-skills";
      flake = false;
    };
  };

  outputs = inputs@{ self, nix-darwin, nix-homebrew, home-manager, nixpkgs, nixpkgs-linux, nixpkgs-unstable, ... }:
    let
      # The one username line to change if this isn't your machine.
      # bootstrap.sh offers to rewrite this for you if your macOS username differs.
      user = "carlosrosales";
      unstableFor = system: import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true; # claude-code is unfree
      };
      pkgs-unstable = unstableFor "aarch64-darwin";
    in
    {
      darwinConfigurations."mac" = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit user; };
        modules = [
          ./configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Rename any pre-existing file HM wants to manage to <name>.backup
            # instead of aborting the activation on a collision.
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = {
              inherit user pkgs-unstable;
              agent-skills = inputs.agent-skills;
            };
            home-manager.users.${user} = import ./home.nix;
          }
        ];
      };

      # atlas: Raspberry Pi 5, Ubuntu (not NixOS), so home-manager runs standalone.
      # Apply on atlas with ./rebuild.sh (or: home-manager switch --flake ~/.dotfiles#carlos@atlas).
      homeConfigurations."carlos@atlas" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs-linux {
          system = "aarch64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          user = "carlos";
          pkgs-unstable = unstableFor "aarch64-linux";
          agent-skills = inputs.agent-skills;
        };
        modules = [ ./home.nix ./hosts/atlas.nix ];
      };
    };
}
