{ config, lib, pkgs, pkgs-unstable, user, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
in

{
  imports = [ ./agents.nix ];

  home.username = user;
  home.homeDirectory = if pkgs.stdenv.isDarwin then "/Users/${user}" else "/home/${user}";
  home.stateVersion = "24.11";
  home.packages = with pkgs; [
    # cli i use constantly
    ripgrep   # fast search
    fd        # fast find
    fzf       # fuzzy finder
    jq        # json on the command line
    lazygit
    neovim
    just      # project task runner: every repo exposes `just check`
  ] ++ lib.optionals pkgs.stdenv.isDarwin [
    # the font everything renders in (the Mac is where the terminal runs)
    nerd-fonts.hack
  ] ++ [
    # coding agents, pinned by flake.lock; update with `nix flake update nixpkgs-unstable`
    pkgs-unstable.claude-code
    pkgs-unstable.codex
    # read-only diff reviewer for agent changes (lazygit is for staging/committing)
    pkgs-unstable.hunk
  ];
  fonts.fontconfig.enable = pkgs.stdenv.isDarwin;
  home.sessionVariables = {
    EDITOR = "nvim";
    # Nix owns the claude binary (read-only store path), so its self-updater must stay off.
    DISABLE_AUTOUPDATER = "1";
    # Prometheus only accepts cumulative counters; Codex sends delta unless told
    # otherwise, and has no config.toml key for it. (Claude: settings.json env.)
    OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE = "cumulative";
  };
  home.sessionPath = [
  "$HOME/.local/bin"
  ];

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;      # ghost text from history
    syntaxHighlighting.enable = true;  # commands turn green when valid
    initContent = ''
      bindkey '^f' autosuggest-accept
      # Allow '# comments' in pasted commands (zsh treats # literally by default).
      setopt interactive_comments
    '';
    shellAliases = {
      ".." = "cd ..";
      add = "git add .";
      push = "git push";
      pull = "git pull";
      m = "git switch main";
      c = "claude";
      co = "codex --profile safe";
    };
  };

  # Per-project toolchains: entering a repo with an .envrc loads its flake dev shell.
  # nix-direnv caches the shell, so re-entering is instant and it survives GC.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
    config.whitelist.prefix = [ "${config.home.homeDirectory}/dev" ];
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Carlos Rosales";
      # GitHub no-reply address: commits link to the account without exposing a real email
      user.email = "51688663+carlostrosales@users.noreply.github.com";
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
    };
    # Personal files that should never land in any repo
    ignores = [
      ".DS_Store"
      ".claude/settings.local.json"
      "CLAUDE.local.md"
    ];
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$cmd_duration$line_break$character";
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
      };
      cmd_duration.format = "[$duration]($style) ";
    };
  };

  # Edit-in-place: the real file stays in my repo, ~/.config just points at it.
  home.file.".config/ghostty" = lib.mkIf pkgs.stdenv.isDarwin {
    source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/ghostty";
  };
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
  home.file.".config/herdr".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/herdr";
  home.file.".claude/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/settings.json";

  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".config/opencode/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
}
