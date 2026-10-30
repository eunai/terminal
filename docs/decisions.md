# Decisions

Newest last. Append a dated entry for each design decision: what was chosen, what was rejected, why.

## 2026-10-29: Bash 5 everywhere

- Login shell is Homebrew Bash 5 (`chsh`), so Claude Code, Codex, and iTerm2 all run it. Rejected: agent-only overrides, because Codex has no shell setting and always uses the login shell.
- launchd user PATH puts Homebrew first so GUI-launched apps find Bash 5.
- zsh setup (oh-my-zsh, powerlevel10k) left in place as a fallback. Its git aliases were not ported; shell history showed none in use.

## 2026-10-29: SPRITE theme

- Prompt: Starship (works in bash; p10k is zsh-only). Rectangular blocks, two lines, git, duration, clock, language versions, and the Otacon failure line.
- Font: Share Tech Mono for text, JetBrains Mono NF for icons. Rejected: Monaspace Krypton (less on-theme), keeping JetBrains Mono (no theme feel).
- Profile shipped as an iTerm2 Dynamic Profile so the original profile stays untouched.
- Chrome: Minimal theme, sage tabs, roomier margins. Rejected: a background image of the sidebar frame (stretches badly).

## 2026-10-29: Contrast and modes

- Contrast held to WCAG AA for text and ANSI colors; dim text and cursor at 3:1.
- One profile with separate light and dark colors following macOS appearance. Rejected: two profiles switched by hand.
- Light mode uses the pale outer frame `#C9CFC2`.
- Dark background softened from `#3D413D` to `#464B46` at the person's request (too contrasty), with ANSI colors, dim text and cursor lifted to keep their targets.
- Starship items on the terminal background use ANSI names instead of a per-prompt appearance hook.

## 2026-10-29: This folder

- `~/.terminal` (first named `~/.bash`, renamed because it covers iTerm2 and Starship, not just bash) is the source of truth with symlinks out; the iTerm2 profile is synced, not symlinked, because iTerm2 rewrites it.
- Colors round-trip: `palette.json` (hex, agent-edited) and `sprite.json` (iTerm2-edited) sync both ways; `sync.sh` refuses to overwrite unsynced edits on either side.
- Local git repository, no remote.

## 2026-10-29: Dark mode becomes dimmed light

- Dark mode is now the light theme at 90% brightness (background `#B5BAAF`, RGB × 0.90), because the person preferred the light look. Replaces the charcoal `#464B46` dark palette (in git history).
- ANSI colors darkened to keep the light-mode targets (normal 5.5, bright 4.5, dim 3). Rejected: reusing light's colors as-is (below AA), darkening only to 4.5 (normal and bright blur together).
- Surfaces (selection, tab, cursor guide, ANSI 7/15) scaled × 0.90 too. Rejected: keeping light's surfaces (selection stands out less).

## 2026-10-29: Dimmed palette at 80%, Automatic chrome

- Dimmed palette lowered to 80% brightness (`#A1A69B`). Rejected: 85% and 75%.
- ANSI colors held at 4.5:1 for both normal and bright, with brights more saturated. Rejected: keeping light's 5.5 target for normals (they turned near-black and hard to tell from text), and reusing light's colors (below AA).
- Selection kept at 85% so selected text stays above 4.5.
- Window theme changed from Minimal to Automatic so the toolbelt and tab bar are dark in Dark mode. iTerm2 offers no toolbelt color setting, and Minimal copies the terminal background into all chrome. Cost: Minimal's merged title bar. Dimmed tab color set to the old charcoal `#464B46`.
- Glossary started in `CONTEXT.md`.

## 2026-10-29: Repo scope and hex swatches

- The repo holds instructions and tooling for editing the terminal experience in iTerm2; `AGENTS.md` leads with that.
- Hex colors are previewed by `hexswatch`, a bash pipe filter that paints each `#RRGGBB` in its own color (24-bit SGR). Rejected: a Change Style trigger plus Python RPC (only tints the first code per line, untested) and Highlight Text triggers (fixed colors only). See `docs/research/20261029_1855-iterm2-hex-color-preview/`.
- Commit messages carry no AI attribution or trailers.

## 2026-10-29: Dimmed palette at 85%

- Dimmed palette raised from 80% to 85% brightness (`#ABB0A5`) at the person's request.
- ANSI keeps the 4.5:1 rule with more saturated brights. Rejected: returning to light's 5.5 / 4.5 targets, which 85% would allow but makes normals darker.
- Selection now scales by the same 0.85 as the background.
