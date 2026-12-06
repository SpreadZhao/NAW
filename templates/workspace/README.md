# NAW workspace

Declare `skills`, `instructions`, and development tools in `flake.nix`.
Enter with `nix develop "path:$PWD"` or direnv, then reload after changing the
configuration or its sources.

Each skill declares `{ src, targets }` and each instruction entry declares
`{ text, targets }`. NAW copies them into `.naw/files/` and links only the
selected target paths. Edit the source files, not the generated entries.

Activation overwrites existing entries at managed target paths and removes
managed symlinks for deselected targets. Maintain the template's `.gitignore`
yourself.

See the [NAW documentation](https://github.com/SpreadZhao/NAW) for workspace
arguments and target paths.
