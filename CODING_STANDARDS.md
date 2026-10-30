# Coding standards

Read during review. These are judgement calls; the mechanical rules are enforced by `githooks/` and `tests/run.sh`, so they are not repeated here.

## Docs use the glossary in each term's own sense

Name domain concepts with the terms in `GLOSSARY.md`. An _Avoid_ list applies only to the meaning of its own entry: "Dimmed palette" is a valid SPRITE term but wrong as a name for the NODE palette, and "Nerd" is fine in "Nerd Font". This is why no script checks it. Dated history (`docs/decisions.md` entries, `docs/research/`) keeps the words of its date.

## Existing commands keep working

When a tool or `sync.sh` gains an argument, its old call keeps working with a default (`sprite` for a theme), and a test calls it the old way. The spec for NODE asked for this and the first build of it broke `build-iterm.py build`.

## Tools stand alone

`sync.sh` runs the Python tools as `python3 -I`, which drops the script's folder from the import path, so one tool cannot import another. A few duplicated lines between tools (theme lookup in `build-iterm.py` and `contrast.py`) are the accepted price; share code only inside one file.

## Tests drive commands from outside

Tests run the repo's own commands (`sync.sh`, the tools, an interactive `bash`, `starship prompt`, `git commit` through the hooks) on a sandbox copy with a temporary `HOME`, and assert what they print or write. A test that imports a tool's functions, or touches the real iTerm2 folders, does not belong in the suite.
