# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

## Layout

Single-context. `docs/decisions.md` is a dated log of the decisions made while setting up the repo; it takes no new entries.

```
/
├── GLOSSARY.md
├── docs/
│   └── decisions.md      ← dated log of setup decisions, closed
├── iterm2/               ← iTerm2's tools and each theme's iTerm2 profile and presets
└── themes/
    └── <theme>/
        └── design.md     ← that theme's color roles, font, prompt layout
                            (themes/sprite/design.md also holds the shared contrast targets)
```

## Before exploring, read these

- **`GLOSSARY.md`** at the repo root.
- **`docs/decisions.md`**: read the entries that touch the area you're about to work in.
- **`themes/<theme>/design.md`**: before changing that theme's color roles, font or prompt layout; `themes/sprite/design.md` before changing a contrast target.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront.

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Record and respect decisions

Don't append to `docs/decisions.md`. Record a new decision's reason with the change: in the doc it affects (`AGENTS.md`, a theme's `design.md`), the changelog, or the commit and pull request text.

If your output contradicts an existing entry, surface it explicitly rather than silently overriding:

> _Contradicts the 2026-10-29 "SPRITE theme" decision (Share Tech Mono font), but worth reopening because…_
