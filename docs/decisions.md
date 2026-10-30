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
