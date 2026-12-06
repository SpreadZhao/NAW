{
  pkgs,
  skills,
  targets,
  instructions,
}:
let
  inherit (pkgs) lib;
  skillsDirectory = import ./skills.nix { inherit pkgs skills; };
  targetLinks = {
    agents = [
      {
        path = ".agents/skills";
        target = "../.naw/skills";
      }
    ];
    agy = [
      {
        path = ".agents/skills";
        target = "../.naw/skills";
      }
      {
        path = "GEMINI.md";
        target = "AGENTS.md";
      }
    ];
    claude = [
      {
        path = ".claude/skills";
        target = "../.naw/skills";
      }
      {
        path = "CLAUDE.md";
        target = "AGENTS.md";
      }
    ];
    codex = [
      {
        path = ".codex/skills";
        target = "../.naw/skills";
      }
    ];
  };
  entries = lib.unique (
    lib.concatMap (target: targetLinks.${target}) targets
    ++ [
      {
        path = "AGENTS.md";
        target = ".naw/AGENTS.md";
      }
    ]
  );
  links = pkgs.writeText "naw-workspace-links" (
    lib.concatMapStrings (entry: "${entry.path}\t${entry.target}\n") entries
  );
  document = pkgs.writeText "naw-workspace-instructions" instructions;
  bundle = pkgs.runCommand "naw-workspace" { } ''
    mkdir -p "$out"
    ln -s ${skillsDirectory} "$out/skills"
    cp ${links} "$out/links"
    cp ${document} "$out/AGENTS.md"
  '';
  program = pkgs.writeShellApplication {
    name = "naw-workspace-activate";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    text = ''
      exec ${pkgs.bash}/bin/bash ${../runtime/workspace.sh} ${bundle}
    '';
  };
in
program // { passthru = { inherit bundle; }; }
