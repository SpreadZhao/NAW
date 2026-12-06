# NAW: Nix Agent Workspace

NAW manages project-scoped agent skills, instructions, and development tools
with Nix. It copies skill sources into the read-only Nix store without
interpreting `SKILL.md` or its metadata, then materializes them inside the
project's `.naw/` directory.

## Project workspaces

Create a project from the template, edit `flake.nix`, then enter its shell:

```sh
nix flake new -t github:SpreadZhao/NAW#workspace my-project
cd my-project
nix develop "path:$PWD"
```

The `path:` reference includes files that Git does not track yet. Declare the
project's skills, instructions and tools with `lib.mkWorkspace`:

```nix
{
  inputs.naw.url = "github:SpreadZhao/NAW";
  inputs.my-skills = {
    url = "github:example/skills";
    flake = false;
  };
  outputs = { naw, my-skills, ... }:
    naw.lib.mkWorkspace {
      skills.example = "${my-skills}/skills/example";
      targets = [ "agents" "claude" ];
      instructions = ''
        Project instructions go here.
      '';
      packages = pkgs: [ pkgs.git pkgs.ripgrep ];
    };
}
```

`mkWorkspace` returns `devShells.<system>.default` and
`checks.<system>.workspace`. On shell entry, the installer finds the nearest
ancestor containing `flake.nix`, prepares that workspace and sets
`NAW_WORKSPACE_ROOT` before running the optional `shellHook`.

| Argument | Default | Purpose |
| --- | --- | --- |
| `skills` | `{ }` | Map skill names to source paths or derivations |
| `targets` | `[ "agents" ]` | Select agent targets from the table below |
| `instructions` | `""` | Text written to `AGENTS.md` |
| `packages` | `pkgs: [ ]` | Development tools; a package list also works |
| `shellHook` | `""` | Shell code run after workspace setup |
| `systems` | `[ "x86_64-linux" "aarch64-linux" ]` | Platforms to build outputs for |

The installer copies declared skills into `.naw/skills` and writes
`instructions` to `.naw/AGENTS.md`, then links each selected target to those
workspace-local files. `AGENTS.md` always links to `.naw/AGENTS.md`; `claude`
also links `CLAUDE.md` to `AGENTS.md`, and `agy` links `GEMINI.md` to
`AGENTS.md`. Re-enter the shell after changing declarations or sources to
refresh `.naw/` and update the links.

Activation overwrites existing entries at managed target paths and removes
managed symlinks for deselected targets. Unselected target paths are left alone.

The installer locks the workspace, stages updates under `.naw/` before swapping
them into place, records the active bundle in `.naw/bundle` to skip redundant
copies when unchanged, and records managed paths in `.naw/links`.
`nix develop` invokes the packaged `naw-workspace-activate` command (Bash,
coreutils, and util-linux) automatically.

## Sources and target paths

`skills` accepts local Nix paths, locked inputs, and derivations. Keep sources
outside generated directories and edit those sources, not the generated copies
or links.

| Target | Project workspace path |
| --- | --- |
| `agents` | `.agents/skills` |
| `agy` | `.agents/skills` and `GEMINI.md` |
| `claude` | `.claude/skills` and `CLAUDE.md` |
| `codex` | `.codex/skills` |

Reload the project shell after changing `flake.nix`, `flake.lock`, or local
skill sources. NAW does not manage `.gitignore`, Git configuration, or the
index. The template's `.gitignore` is an ordinary project file.

## Develop NAW

This repository uses its local `lib.mkWorkspace` for development. Enter with
`nix develop "path:$PWD"` while new sources are untracked, or use `nix develop`
and direnv once they are tracked. The shell provides nixfmt, ShellCheck, shfmt,
Statix, deadnix, Git and ripgrep.

NAW installs its local `naw-development` skill for agents and Claude and generates
their instructions from `flake.nix`. Edit that source and `skills/`, then re-enter
the shell. Generated links and `.naw/` state are ignored by Git.

Run `nix flake check "path:$PWD"` to check the exports and build the workspace
bundle. For installer changes, also test the affected behavior in an isolated
temporary workspace. See the [development skill](skills/naw-development/SKILL.md)
for module ownership and maintenance constraints.
