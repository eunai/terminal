# Theme ideas

Game and screen UIs that could inspire a palette, a prompt layout, or a new theme alongside SPRITE. Use this list when the person asks for a new theme, a variant palette, or inspiration. Each entry says what the UI looks like and how it would fit with SPRITE.

## Built

### MGS2 Name Entry: NODE
The form Raiden fills in at a Node: pale gray-green labels on a near-black panel, a green input block, red molecule drawings. Built as the NODE theme in `themes/node/` (design doc there): a dark-background theme with red used only as ANSI red, and a prompt of labels instead of panels.

### Amber CRT and Fallout: New Vegas Pip-Boy: PHOSPHOR
1980s amber monochrome CRTs (IBM-compatible PCs, the early Bloomberg Terminal) and the amber Pip-Boy, with equal weight. Built as the PHOSPHOR theme in `themes/phosphor/` (design doc there): amber `#FFB000` on warm black, ANSI hues tinted toward amber, inverse-amber selection, a blinking cursor, and labels with one panel for the tag. The first theme not from MGS2.

### World of Warcraft: Legion, Suramar at dusk: SURAMAR
The Nightborne city at dusk: a starry violet sky over lavender stone, cobalt domes, crimson autumn trees, a sunset band and the fel-green beam over the Nighthold. Built as the SURAMAR theme in `themes/suramar/` (design doc there): a dark theme with a mid-dark indigo-slate background (`#282E57`) instead of near-black, lifted accents, fel green as the signature color, and labels with one panel for the tag. The first theme from a game scene rather than a screen.

### Cherry blossom at night: SAKURA
A subject rather than a screen or a scene: cherry blossom against a night sky. Built as the SAKURA theme in `themes/sakura/` (design doc there): saturated blossom pink text (`#FFB7C5`) on a plum near-black at NODE's lightness, a deep blossom pink blinking cursor and tag, violet magenta, an orange-red as the one loud color, and labels with one panel for the tag. The first theme from a subject, with no reference images.

Most entries are **diegetic**: a screen that exists inside the game world, as Otacon's photo viewer does. A diegetic UI brings a story with it, and that story helps when choosing color roles.

**Fit** is judged against `themes/sprite/design.md`: SPRITE keeps a light background in both the Light palette and the Dimmed palette. A UI with a dark background fits as a new theme, not as a SPRITE palette. These notes describe each look in words only. Before drafting hex values, look at reference images of the UI.

## Same lineage (Kojima)

### MGS1 Codec
Green phosphor, a frequency readout and scanline portraits. It's the closest sibling to SPRITE.
**Fit:** a dark-background theme; it could be paired with SPRITE as its dark counterpart.

### Snatcher (JORDAN) and Policenauts
Chunky 80s and 90s cyberpunk computer terminals in anime-tech style. This is where the MGS look comes from.
**Fit:** a dark-background theme with saturated accent colors.

### MGSV iDroid
An amber and orange holographic tablet, clean and tactical.
**Fit:** a dark-background theme with amber as the main accent.

### Death Stranding
A pale, airy UI with lots of white, cool blues and thin lines.
**Fit:** a light-background theme, so it is the closest to SPRITE's design; a candidate Light palette.

## In-game computers and fake operating systems

### Alien: Isolation (Seegson and Weyland-Yutani terminals)
Retro-future 1979 CRTs: green and cyan on black with heavy bloom.
**Fit:** a dark-background theme. Bloom and scanlines map to iTerm2's blur and transparency settings, not to the palette.

### Hypnospace Outlaw
A fake late-90s OS and internet, garish and charming.
**Fit:** a light-background theme with loud accent colors; meeting the contrast targets will take work.

### Her Story
A 90s police database on a CRT, mundane in a good way.
**Fit:** a muted dark-background theme.

### Signalis
Dystopian terminals in deep red and teal pixel art.
**Fit:** a dark-background theme with two accent colors.

### Hacknet and Uplink
Games that are themselves hacker terminals. Hacknet ships alternate color themes.
**Fit:** a dark-background theme; Hacknet's built-in themes show variants of one layout.

### Serial Experiments Lain (PS1 game and anime)
The Navi and Copland OS look: cryptic, unsettling, very distinctive.
**Fit:** a dark-background theme.

## Strong graphic design

### NieR: Automata
A beige and sepia parchment UI with dark-brown text, elegant and minimal.
**Fit:** a light-background theme, close to SPRITE's design; a candidate Light palette.

### Persona 5, Persona 3 Reload, Persona 4
Persona 5 is red, black and white, aggressive and stylish. Persona 3 Reload (deep blue) and Persona 4 (yellow) are softer.
**Fit:** high-contrast themes; Persona 4's yellow could work on a light background.

### Wipeout (The Designers Republic)
90s Swiss-style rave graphics: bold type and a few loud accent colors.
**Fit:** inspiration for the prompt's panels as much as for the palette.

### Deus Ex: Human Revolution
Black and gold, a "cyber-Renaissance" look.
**Fit:** a dark-background theme with gold as the main accent.

## Cute

### EarthBound / Mother
The text windows have selectable "flavors" (Plain, Mint, Strawberry, Banana, Peanut): a theme switcher inside the game.
**Fit:** borrow the idea, not just a palette. Several named variants of one theme, as SPRITE already has with the Light palette and the Dimmed palette.

### Original Game Boy (DMG)
A four-shade pea-green palette, tiny and cozy.
**Fit:** a light-background theme; four lightness steps make the contrast targets easy to plan.

### Animal Crossing NookPhone
Soft pastels and rounded, friendly shapes.
**Fit:** a light-background theme; pastels need darker text colors to meet the contrast targets.

### Wii Menu and Wii Shop
Clean white with light blue, plus nostalgia.
**Fit:** a light-background theme.

### Doki Doki Literature Club
Pastel pink that hides something creepy.
**Fit:** a light-background theme, perhaps with a darker variant as the twist.
