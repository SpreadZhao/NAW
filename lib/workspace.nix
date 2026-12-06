{
  pkgs,
  skills,
  instructions,
}:
let
  inherit (pkgs) lib;

  targetMap = {
    agents = {
      skillDir = ".agents/skills";
      skillBucket = "agents";
      instructionFile = "AGENTS.md";
    };
    agy = {
      skillDir = ".agents/skills";
      skillBucket = "agents";
      instructionFile = "GEMINI.md";
    };
    claude = {
      skillDir = ".claude/skills";
      skillBucket = "claude";
      instructionFile = "CLAUDE.md";
    };
    codex = {
      skillDir = ".codex/skills";
      skillBucket = "codex";
      instructionFile = "AGENTS.md";
    };
  };

  lookupTarget =
    target:
    if builtins.hasAttr target targetMap then
      targetMap.${target}
    else
      throw "naw: unknown target '${target}'";

  skillBuckets = {
    agents = ".agents/skills";
    claude = ".claude/skills";
    codex = ".codex/skills";
  };

  skillsForBucket =
    bucket:
    lib.mapAttrs (_: skill: skill.src) (
      lib.filterAttrs (
        _: skill: builtins.any (target: (lookupTarget target).skillBucket == bucket) skill.targets
      ) skills
    );

  activeSkillBuckets = lib.filterAttrs (_: bucketSkills: bucketSkills != { }) (
    lib.mapAttrs (bucket: _: skillsForBucket bucket) skillBuckets
  );

  skillDirs = lib.mapAttrs (
    _: bucketSkills:
    import ./skills.nix {
      inherit pkgs;
      skills = bucketSkills;
    }
  ) activeSkillBuckets;

  instructionFiles = [
    "AGENTS.md"
    "CLAUDE.md"
    "GEMINI.md"
  ];

  instructionTextFor =
    file:
    let
      parts = builtins.filter (text: text != "") (
        map (entry: entry.text) (
          builtins.filter (
            entry: builtins.any (target: (lookupTarget target).instructionFile == file) entry.targets
          ) instructions
        )
      );
    in
    lib.concatStringsSep "\n\n" parts;

  activeInstructions = lib.filterAttrs (_: text: text != "") (
    lib.genAttrs instructionFiles instructionTextFor
  );

  instructionDocs = lib.mapAttrs (
    file: text: pkgs.writeText "naw-instruction-${file}" text
  ) activeInstructions;

  entries =
    (lib.mapAttrsToList (bucket: _: {
      path = skillBuckets.${bucket};
      target = "../.naw/files/skills/${bucket}";
    }) activeSkillBuckets)
    ++ (lib.mapAttrsToList (file: _: {
      path = file;
      target = ".naw/files/instructions/${file}";
    }) activeInstructions);

  links = pkgs.writeText "naw-workspace-links" (
    lib.concatMapStrings (entry: "${entry.path}\t${entry.target}\n") entries
  );

  bundle = pkgs.runCommand "naw-workspace" { } (
    ''
      mkdir -p "$out/files"
      cp ${links} "$out/links"
    ''
    + lib.optionalString (skillDirs != { }) ''
      mkdir -p "$out/files/skills"
    ''
    + lib.concatStrings (
      lib.mapAttrsToList (bucket: dir: ''
        ln -s ${dir} "$out/files/skills/${bucket}"
      '') skillDirs
    )
    + lib.optionalString (instructionDocs != { }) ''
      mkdir -p "$out/files/instructions"
    ''
    + lib.concatStrings (
      lib.mapAttrsToList (file: doc: ''
        cp ${doc} "$out/files/instructions/${file}"
      '') instructionDocs
    )
  );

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
