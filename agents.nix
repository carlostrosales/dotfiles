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
in
{
  home.file =
    skillsInto ".claude/skills"    # Claude Code
    // skillsInto ".agents/skills" # Codex (user scope)
    // agentFiles;
}
