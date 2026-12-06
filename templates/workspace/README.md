# NAW workspace

Declare skills, targets, instructions and development tools in `flake.nix`.
Enter with `nix develop "path:$PWD"` or direnv, then reload after changing the
configuration or its sources.

NAW copies declared skills and `instructions` into `.naw/` inside the workspace
and links each selected target to them. `AGENTS.md` always links to
`.naw/AGENTS.md`; `claude` links `CLAUDE.md` to `AGENTS.md`, and `agy` links
`GEMINI.md` to `AGENTS.md`. Edit the source files, not the generated entries.

Activation overwrites existing entries at managed target paths and removes
managed symlinks for deselected targets. Maintain the template's `.gitignore`
yourself.

See the [NAW documentation](https://github.com/SpreadZhao/NAW) for workspace
arguments and the separate Home Manager global-skills module.
