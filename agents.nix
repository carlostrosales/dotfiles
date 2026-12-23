# Agent skills and subagents, shared by Claude Code and Codex.
#
# Two sources:
#   1. Third-party pack (addyosmani/agent-skills), pinned by flake.lock.
#      Read-only store paths. To change one, fork it into home/skills/.
#   2. My own skills in home/skills/<name>/, linked live: edit and they apply,
#      no rebuild. Adding a NEW skill folder needs `git add` + rebuild.
#
# Each skill is linked individually, so ~/.claude/skills stays a real folder
# where tools (Rex, Claude account sync) can still install their own skills.
{ config, lib, agent-skills, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
  live = config.lib.file.mkOutOfStoreSymlink;

  # Enabled from the pack. Each one costs context in every session: keep it lean.
  packSkills = [
    "api-and-interface-design"
    "ci-cd-and-automation"
    "documentation-and-adrs"
    "frontend-ui-engineering"
    "git-workflow-and-versioning"
    "observability-and-instrumentation"
    "performance-optimization"
    "security-and-hardening"
    "spec-driven-development"
    "test-driven-development"
    "doubt-driven-development"
  ];

  packAgents = [
    "code-reviewer"
    "security-auditor"
    "test-engineer"
    "web-performance-auditor"
  ];

  # Every folder under home/skills is one of my skills.
  mySkills = builtins.attrNames
    (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./home/skills));

  # Link all skills into one agent's skills folder.
  skillsInto = dir:
    lib.listToAttrs (map (s: lib.nameValuePair "${dir}/${s}" {
      source = "${agent-skills}/skills/${s}";
    }) packSkills)
    // lib.listToAttrs (map (s: lib.nameValuePair "${dir}/${s}" {
      source = live "${dotfiles}/home/skills/${s}";
    }) mySkills);

  agentFiles = lib.listToAttrs (map (a: lib.nameValuePair ".claude/agents/${a}.md" {
    source = "${agent-skills}/agents/${a}.md";
  }) packAgents);

  # Telemetry collector on atlas (Phase 9), reached over Tailscale from every machine.
  otlpHttp = "http://atlas.tailffe20a.ts.net:4318";

  # Codex guardrails, the counterpart of Claude's settings.json deny list + sandbox.
  # Lives in its own profile file because ~/.codex/config.toml is written by the
  # Codex app (state). Selected with `codex --profile safe` (the `co` alias).
  # Generated so the absolute paths are right on every machine (Mac and atlas).
  codexSafeProfile = let h = config.home.homeDirectory; in ''
    # Managed by ~/.dotfiles/agents.nix — edit there, then rebuild.
    approval_policy = "on-request"
    default_permissions = "guarded"
    check_for_update_on_startup = false   # Nix pins and updates Codex

    [permissions.guarded]
    description = "Workspace writes; credentials hidden; network per :workspace"
    extends = ":workspace"

    [permissions.guarded.filesystem]
    "${h}/.ssh" = "deny"
    "${h}/.aws" = "deny"
    "${h}/.kube" = "deny"
    "${h}/.gnupg" = "deny"
    "${h}/.docker/config.json" = "deny"
    "${h}/.npmrc" = "deny"
    "${h}/.claude.json" = "deny"

    [shell_environment_policy]
    inherit = "all"
    ignore_default_excludes = false       # strip *KEY*, *SECRET*, *TOKEN* vars from commands
  '';

  # [otel] goes in the user-level ~/.codex/config.toml, where Codex documents it, so
  # it applies with or without `--profile safe`. That file is Codex's own (it writes trusted projects etc.), so
  # we don't own it; we keep one marked block in it, rewritten on every rebuild.
  codexOtelBlock = ''
    # >>> managed by ~/.dotfiles/agents.nix (telemetry) >>>
    [otel]
    environment = "personal"
    log_user_prompt = false

    [otel.exporter.otlp-http]
    endpoint = "${otlpHttp}/v1/logs"
    protocol = "binary"

    [otel.metrics_exporter.otlp-http]
    endpoint = "${otlpHttp}/v1/metrics"
    protocol = "binary"
    # <<< managed by ~/.dotfiles/agents.nix (telemetry) <<<
  '';
in
{
  home.activation.codexOtel = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.codex/config.toml"
    run mkdir -p "$HOME/.codex"
    run touch "$f"
    # drop the old managed block, then append the current one
    run sed -i.bak '/^# >>> managed by ~\/.dotfiles\/agents.nix (telemetry) >>>$/,/^# <<< managed by ~\/.dotfiles\/agents.nix (telemetry) <<<$/d' "$f"
    if grep -q '^\[otel' "$f"; then
      echo "codexOtel: $f already has an unmanaged [otel] table; not adding ours" >&2
    else
      printf '\n%s' ${lib.escapeShellArg codexOtelBlock} >> "$f"
    fi
  '';

  home.file =
    skillsInto ".claude/skills"    # Claude Code
    // skillsInto ".agents/skills" # Codex (user scope)
    // agentFiles
    // { ".codex/safe.config.toml".text = codexSafeProfile; };
}
