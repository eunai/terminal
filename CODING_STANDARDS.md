# Coding standards

Read during review. These are judgement calls; the mechanical rules are enforced by `githooks/` and `tests/run.sh`, so they are not repeated here.

## Docs use the glossary in each term's own sense

Name domain concepts with the terms in `GLOSSARY.md`. An _Avoid_ list applies only to the meaning of its own entry: "Dimmed palette" is a valid SPRITE term but wrong as a name for the NODE palette, and "Nerd" is fine in "Nerd Font". This is why no script checks it. Dated history (`docs/decisions.md` entries, `docs/research/`) keeps the words of its date.

## Existing commands keep working

When a tool or `sync.sh` gains an argument, its old call keeps working with a default (`sprite` for a theme), and a test calls it the old way. The spec for NODE asked for this and the first build of it broke `build-iterm.py build` (now `iterm2/build.py build`). When a command moves, a wrapper keeps the old call: `./sync.sh`, `./install.sh`, `tools/contrast.py` and `iterm2/build.py` start `terminal-themes` with the same arguments, output and exit status.

## Theme facts live in the Theme module

`src/terminal_themes/theme.py` is the one place that knows a theme: lookup and the unknown-theme message, the default theme, palette pair or single palette, hex to iTerm2 conversion, preset names and the live profile's location (from `HOME`, so tests redirect it). The rest of the tool (the sync decisions, the install steps, the contrast check, the profile build) asks it rather than reading `themes/` itself.

## Tests drive commands from outside

Tests run the repo's own commands (`sync.sh`, the tools, an interactive `bash`, `starship prompt`, `git commit` through the hooks) on a sandbox copy with a temporary `HOME`, and assert what they print or write. A test that imports a tool's functions, or touches the real iTerm2 folders, does not belong in the suite.
