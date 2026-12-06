{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.naw.globalSkills;
  source = import ../lib/skills.nix {
    inherit pkgs;
    inherit (cfg) skills;
  };
  directories = {
    agents = ".agents/skills";
    claude = ".claude/skills";
    codex = ".codex/skills";
  };
  directoryTargets = lib.filter (target: target != "agy") (lib.unique cfg.targets);
  hasAgy = builtins.elem "agy" cfg.targets;
  agySkillsConfig = pkgs.writeText "naw-agy-global-skills.json" (
    builtins.toJSON {
      entries = [
        {
          path = "${source}";
        }
      ];
    }
    + "\n"
  );
in
{
  options.programs.naw.globalSkills = {
    enable = lib.mkEnableOption "NAW global skills";
    skills = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Skill names mapped to source paths or derivations.";
    };
    targets = lib.mkOption {
      type = lib.types.listOf (
        lib.types.enum [
          "agents"
          "agy"
          "claude"
          "codex"
        ]
      );
      default = [ "agents" ];
      description = "Agent targets managed by Home Manager.";
    };
  };
  config = lib.mkIf cfg.enable {
    home.file =
      lib.genAttrs (map (target: directories.${target}) directoryTargets) (_: {
        inherit source;
        recursive = false;
      })
      // lib.optionalAttrs hasAgy {
        ".gemini/config/skills.json".source = agySkillsConfig;
      };
  };
}
