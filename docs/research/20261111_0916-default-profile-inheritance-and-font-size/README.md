# iTerm2: sharing settings through the parent profile, and the font size after Cmd+0 then Cmd+- five times

Researched 2026-11-11 against iTerm2 [`v3.7.7`](https://github.com/gnachman/iTerm2/releases/tag/v3.7.7) (commit [`e0025340`](https://github.com/gnachman/iTerm2/tree/e0025340b49a2fc6415f490d77bbead5d3e0583e), 2026-11-03), which is the version installed on this Mac (`defaults read /Applications/iTerm.app/Contents/Info CFBundleShortVersionString` → `3.7.7`), and the iTerm2 documentation at [iterm2.com/documentation-dynamic-profiles.html](https://iterm2.com/documentation-dynamic-profiles.html).

Source links below use `SRC` = `https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e`.

**Scope.** By the person's choice this note covers iTerm2 only. Windows Terminal (its `profiles.defaults` and its font-size step) was left out and not researched.

**How the claims were checked.** Every claim about iTerm2's behavior comes from reading the source at the tag above, not from running it; nothing was tested, and the live profiles and preferences were only read. Claims about this Mac come from the repo files and a read-only parse of `~/Library/Preferences/com.googlecode.iterm2.plist`. Anything not backed by one of these is marked unverified.

Terms follow [GLOSSARY.md](../../../GLOSSARY.md). The profile that the glossary calls the **Parent profile** is the one literally named "Default"; the **Default profile** is the theme new windows open with (PHOSPHOR). The two are easy to mix up; this note keeps them apart.

## Question

1. Can the four theme profiles (SPRITE, NODE, PHOSPHOR, SURAMAR) carry mostly colors, while the settings the person likes everywhere (font, font size, other non-color settings) live once in the Parent profile and carry over? What would the change involve?
2. After Cmd+0 and then Cmd+- five times, what font size does each profile show, and what "Normal Font" value would make that size the profile's own (so Cmd+0 lands there)?

## Short answer

**1. Partly yes.** It works with the mechanism the repo already uses, but with four catches.

- A theme's profile takes **every key it leaves out** from the Parent profile. The copy is made **when iTerm2 loads the theme's file**, not live: editing the Parent profile in Settings changes nothing in the themes until iTerm2 reloads the Dynamic Profiles folder (any change to a file in it, such as `./sync.sh push <any theme>`, reloads **all** of its files) or restarts.
- The Parent profile is **not a file in the repo**. It lives in iTerm2's preferences and has a different GUID on each Mac. A theme that drops its font would take whatever that Mac's "Default" has. This Mac's is `JetBrainsMonoNFM-Regular 14`, not Share Tech Mono 18, so dropping the keys today would change every theme.
- A **missing Parent profile means no inheritance at all**, not a fall-back to the Default profile as the documentation says. The source returns nothing to merge from. That is what happened on the second Mac before commit `c698081`.
- **Compound values do not merge.** A theme that sets `Keyboard Map` or `Triggers` replaces the parent's whole value. The themes' 8 Auto-swatches triggers already replace the Parent profile's 2 Claude Code workgroup triggers.
- What could move: the font group (`Normal Font`, `Non Ascii Font`, `Use Non-ASCII Font`, `Use Bold Font`, `ASCII Ligatures`), blur and transparency, the cursor blink, `Keyboard Map`, `Option Key Sends`. The font group is part of each theme's design in `design.md` (Share Tech Mono has one weight, so `Use Bold Font` is off), so moving it changes what `design.md` says too. Today all four themes carry the **same** font group, so there is nothing per-theme to lose.
- Recommendation: [Option A](#options-and-recommendation) (the person's Parent profile owns the font group; the repo documents the values and `./sync.sh status` reads and reports them), or Option B (a repo-owned shared profile) if a fresh Mac must come up right without a manual step.

**2. Four presses give 14 pt for the theme profiles and 10 pt for the Parent profile; five presses give 13 pt and 9 pt.** Each press takes off exactly 1 point.

- Each Cmd+- ("Make Text Smaller") adds `-1` to the point size, truncated to an integer, with a floor of 2 and a ceiling of 200. The step is additive, never a ratio, and is the same in 3.3.0, 3.5.0 and 3.7.7.
- Cmd+0 is "Make Text Normal Size" (not "Restore Text Size"): it re-reads the profile's font.

- **Four presses (Cmd+0, then Cmd+- four times):**
  - SPRITE, NODE, PHOSPHOR, SURAMAR: `ShareTechMono-Regular 18` → 17 → 16 → 15 → **14**. The non-ASCII font, `JetBrainsMonoNFM-Regular 14`, shrinks by the same 4 → 13 → 12 → 11 → **10**.
  - Parent profile "Default": `JetBrainsMonoNFM-Regular 14` → 13 → 12 → 11 → **10**. Its non-ASCII font (`Monaco 12`) is switched off, so it plays no part (it would reach 8).
  - For Cmd+0 to land on that size, set `"Normal Font": "ShareTechMono-Regular 14"` and `"Non Ascii Font": "JetBrainsMonoNFM-Regular 10"` (keeps the 4 pt gap) in each theme; for the Parent profile, `JetBrainsMonoNFM-Regular 10`.
- **Five presses (Cmd+0, then Cmd+- five times):** the same arithmetic, one more step:
  - SPRITE, NODE, PHOSPHOR, SURAMAR: `ShareTechMono-Regular 18` → 17 → 16 → 15 → 14 → **13**. The non-ASCII font, `JetBrainsMonoNFM-Regular 14`, shrinks by the same 5 → **9**.
  - Parent profile "Default": `JetBrainsMonoNFM-Regular 14` → **9**. Its non-ASCII font (`Monaco 12`) is switched off, so it plays no part (it would reach 7).
  - For Cmd+0 to land on that size, set `"Normal Font": "ShareTechMono-Regular 13"` (and `"Non Ascii Font": "JetBrainsMonoNFM-Regular 9"` to keep the 4 pt gap the themes have now) in each theme; for the Parent profile, `JetBrainsMonoNFM-Regular 9`.

## Findings

### 1. What a dynamic profile inherits, and when

**Documentation** ([Dynamic Profiles](https://iterm2.com/documentation-dynamic-profiles.html)):

- "Any attribute not specified will inherit its value from the default profile, or a specified "parent" profile."
- `Dynamic Profile Parent Name` picks the parent by name; "Profile names are not guaranteed to be unique". `Dynamic Profile Parent GUID` (since 3.4.9) "takes precedence over `Dynamic Profile Parent Name`".
- "If no profile with the specified name is found, the default profile is used instead."
- "The only way to change a dynamic profile is to modify its parent profile or to modify the property list file. If you change its properties through the Settings UI those changes will _not_ be reflected in the property list", unless the profile is marked `"Rewritable": true`.
- "While iTerm2 runs, it monitors the contents of that folder. Any time the folder's contents change, all files in it are reloaded."

**Source: the merge is a copy made at load time.**

- `profileByMergingProfile:intoProfile:` starts from the child and, for every key in the parent, keeps the child's value if the child has the key, otherwise copies the parent's ([`iTermDynamicProfileManager.m#L680-L691`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m#L680-L691)). The result is stored in the profile model as an ordinary profile (`addDynamicProfile:` L727-L741, `updateDynamicProfile:` L614-L619). So the answer to "every key it omits?" is yes, **top-level keys only**: a dictionary or array value (`Keyboard Map`, `Triggers`, `Status Bar Layout`) is taken whole from the child or whole from the parent, never combined.
- One exception is added by `addDynamicProfile:`: it drops the parent's deprecated `Default Bookmark` key, so a child cannot become the default profile by inheritance (the comment cites iTerm2 issue 4115).
- A second rule, `shouldDisableSeparateColorsForDynamicProfile:` (L632-L678), turns `Use Separate Colors for Light and Dark Mode` off for a child that has only unsuffixed colors under a parent that uses separate colors. The repo's profiles set the key to `true` and carry suffixed colors, so the rule does not fire.
- The lookup is by name through `bookmarkWithName:`, which returns the **first** profile of that name in the model ([`ProfileModel.m#L827-L836`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L827-L836)). The GUID is tried first (`prototypeForDynamicProfile:`, L694-L725).
- If a profile names **no** parent, the prototype is `[[ProfileModel sharedInstance] defaultBookmark]`, the profile new windows open with (L696-L699). On this Mac that is PHOSPHOR. The repo avoids it by naming "Default" in every theme.

**When the merge runs.** It runs from `reloadDynamicProfiles`, which has exactly these callers: iTerm2's startup ([`ITAddressBookMgr.m#L369-L376`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L369-L376), after the saved profiles load), the folder and symlink watcher (`somethingChanged`, L283-L294; watched paths in `pathsToWatch`, L136-L169), and a one-time hotkey-window migration. `reallyReloadDynamicProfiles` (L321-L381) reads **every** file in the folder, so a change to any one file re-merges all the themes.

**Does editing Default propagate?** No code path re-merges a child when its parent changes. The manager's only observer of profile changes, `profileDidChange:` (L774-L787), handles the opposite direction: it rewrites a changed **dynamic** profile's file, and returns at once for any other profile. So:

- An edit to the Parent profile in Settings changes the Parent only. The themes keep the copies made at the last reload.
- The edit reaches the themes at the next reload: iTerm2 restart, or a change in the Dynamic Profiles folder. `./sync.sh push <theme>` copies a file into that folder, which reloads all four themes; this relies on the file watcher noticing a rewrite of identical content, which was **not tested** (unverified).
- Open sessions: after a reload, each session whose shared profile changed re-applies it (`PseudoTerminal reloadBookmarks` → `PTYSession reloadProfile`, [`PTYSession.m#L6070-L6107`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L6070-L6107), `sharedProfileDidChange`, L5946 onward). A session whose setting was changed in that session alone (for example the font after Cmd+-) keeps its own value for that key. This part was read, not traced to the last line.

**Evidence from the repo.** The PHOSPHOR design note says iTerm2 "dropped `Cursor Type` from the profile because it equals the parent's value" ([`themes/phosphor/design.md`](../../../themes/phosphor/design.md)); the source below explains it.

### 2. Limits and gotchas

**Missing parent: nothing is inherited.** `prototypeForDynamicProfile:` reports "Dynamic profile … references unknown parent … Using default profile as parent." and then `return nil` (L723). With a `nil` prototype the merge loop has nothing to iterate, so the child keeps only the keys in its own file. The message and the documentation say the default profile is used; this source does not. It matches what commit `c698081` observed on the second Mac ("the themes inherited nothing"). A theme left without a font would then get iTerm2's built-in defaults. Source reading only; not reproduced.

**A Settings edit to a child writes only differences.** For a profile marked `Rewritable` (all four are), `profileForRewritingBasedOn:` ([L822-L871](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m#L822-L871)) starts from the file on disk and, per key:

- drops it if the Settings value is missing;
- always writes `Guid`, `Name`, `Use Separate Colors for Light and Dark Mode` and `Rewritable`;
- **drops it if it equals the parent's value** (`iTermProfilePreferences objectForKey:inProfile:prototype`, which also counts iTerm2's built-in default when the parent lacks the key: "Is a default value or value set by parent. Don't write it to disk.");
- keeps the on-disk text if the value did not change; otherwise writes the new value.

So CLAUDE.md is right. Consequence for this plan: a theme that sets a font equal to the Parent profile's font loses that key at its next Settings edit, and `./sync.sh pull` brings the smaller file back. That is harmless but looks like a diff. A theme that sets a different font keeps it.

The write goes to `DynamicProfiles/<theme>.json` only (`writeModifiedProfile:toFile:`, `atomically:NO`); that write is itself a change in the watched folder, so a reload follows (read from source, not observed).

**A Settings edit to a child without `Rewritable` is lost** at the next reload (documentation, and the warning text in `ProfilePreferencesViewController.m#L1245-L1252`). All four repo profiles set `"Rewritable": true`.

**Compound keys replace, not merge.** `Triggers` is the live example. The Parent profile on this Mac holds two Claude Code workgroup triggers (`iTermEnterWorkgroupTrigger`, `iTermExitWorkgroupTrigger`, parameter `builtin.claudeCode`). Each theme's `Triggers` holds the 8 Auto-swatches triggers, so the themes do **not** get the two Claude Code triggers (the plist shows 8 in each theme, 2 in "Default"). To have both, the theme's list would have to include the two. This is a finding about the current setup, not part of the plan.

**Dynamic profiles as the default profile.** Supported. At startup iTerm2 loads the saved profiles, reloads the dynamic ones, and if the saved `Default Bookmark Guid` belongs to a dynamic profile that only now exists, it calls `setDefaultByGuid:` ([`ITAddressBookMgr.m#L308`, L369-L376](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L369-L376)). That is how PHOSPHOR is the default profile here.

**A dynamic profile as a parent.** Not forbidden: the lookup searches the whole model. But the merge is a snapshot, and `reallyReloadDynamicProfiles` adds and updates profiles in file-name order (documentation: "loaded in alphabetical order by filename"), so a child sees the parent as it was in the model when the child is processed. A parent file would have to sort before its children. Not tested (unverified), and not needed for Option A.

### 3. How PHOSPHOR relates to the profile named "Default"

On this Mac (`~/Library/Preferences/com.googlecode.iterm2.plist`, read only):

| Profile | GUID | Kind | Role |
|---|---|---|---|
| Default | `5AAFFEBA-C5F6-4F8B-8FA7-18166C07FE77` | ordinary profile in the plist | the **Parent profile** of all four themes (found by name) |
| PHOSPHOR | `66417556-39F6-45DE-AB0B-B4DB2A94DB55` | dynamic profile (`phosphor.json`) | the **Default profile**: `Default Bookmark Guid` is its GUID, which `install.sh` writes (`defaults write com.googlecode.iterm2 "Default Bookmark Guid" -string "$PHOSPHOR_GUID"`) |

So the profile named "Default" is **not** iTerm2's default profile here, and PHOSPHOR (the default profile) has "Default" as its parent. Effects on the plan:

- Moving settings into "Default" changes how the four themes look and how the profile called "Default" itself looks. A new window (Cmd+N) opens PHOSPHOR, so it shows the shared settings only because PHOSPHOR inherits them; you never see the profile "Default" unless you pick it.
- iTerm2's documentation says a child without a parent takes the "default profile". For this repo that would be PHOSPHOR, whose own parent is "Default". Every theme names its parent, so the case does not arise. Keep it that way if a shared profile (Option B) is added: it must name "Default" too, or it would inherit from PHOSPHOR, which inherits from it.
- The wording of the request ("the Default profile") means the **Parent profile** named "Default". [GLOSSARY.md](../../../GLOSSARY.md) already keeps the two terms apart; the plan needs no change to which profile is the default profile.

### 4. What the theme profiles set today that is not a color

`iterm2/<theme>/profile.json` has 104 to 105 keys; the rest are colors except about 21 (24 distinct non-color keys across the four files). Non-color keys, by theme (read with a script from the four files; "same" means equal in all four):

| Key | SPRITE | NODE | PHOSPHOR | SURAMAR | Parent profile "Default" (this Mac) |
|---|---|---|---|---|---|
| `Normal Font` | ShareTechMono-Regular 18 | same | same | same | JetBrainsMonoNFM-Regular 14 |
| `Non Ascii Font` | JetBrainsMonoNFM-Regular 14 | same | same | same | Monaco 12 |
| `Use Non-ASCII Font` | true | same | same | same | false |
| `Use Bold Font` | false | same | same | same | true |
| `ASCII Ligatures` | true | same | same | same | false |
| `Blinking Cursor` | true | same | same | same | false |
| `Cursor Type` | absent | **2** | absent | absent | 2 (block) |
| `Blur` / `Blur Radius` | true / 4 | same | same | same | false / absent |
| `Transparency` | 0.0111 | 0.0111 | 0.01 | 0.01 | 0.0 |
| `Blink Allowed`, `Animate Movement` | true | same | same | same | absent |
| `Option Key Sends` | **2** (Esc+) | absent | absent | absent | 0 (normal) |
| `Keyboard Map` | 8 entries | same 8 | same 8 | same 8 | `{}` (empty) |
| `Triggers` | 8 (Auto-swatches) | same | same | same | 2 (Claude Code workgroup) |
| `Triggers Use Interpolated Strings`, `Enable Triggers in Interactive Apps` | true | same | same | same | absent / n.a. |
| `Show Status Bar`, `Status Bar Layout` | absent | absent | on, working directory and git, amber text | on, same components, lavender text | absent |
| `Rewritable` | true | same | same | same | n.a. |
| `Name`, `Guid`, `Dynamic Profile Parent Name` | identity, written by the build | | | | |

What is **not** in any theme profile (so already inherited): window and session geometry (`Columns` 80, `Rows` 25), `Scrollback Lines` 1000, `Terminal Type`, `Character Encoding`, `Horizontal Spacing` and `Vertical Spacing` (1.0), `Window Type`, bell settings, `Prompt Before Closing 2`, `Use Italic Font`, and `Cursor Type` in three of the four.

Which of these are design and which are only habit, from `themes/*/design.md`:

- **Design, deliberate:** the font group. SPRITE's design says Share Tech Mono is "the closest match to the screen's wide capitals", has "a single weight, so `Use Bold Font` is off", and that "Ligatures are on"; the other three say "Fonts as SPRITE". NODE adds that its capitals are close to the screen's lettering. The 4 pt offset of the non-ASCII font is also stated (SPRITE: "raise it … if icons look small next to text"). The blinking block cursor is design for NODE, PHOSPHOR ("the one nod to flicker") and SURAMAR; SPRITE's `design.md` also states "The cursor blinks on both platforms".
- **Shared by the build, not a theme choice:** the 8 triggers and their two companion keys (`auto-swatches/triggers.json`, owned by `iterm2/build.py`), `Use Separate Colors for Light and Dark Mode`, the parent name, `Guid`, `Name`.
- **Habit, differs without meaning:** `Transparency` 0.0111 vs 0.01 (SPRITE and NODE vs PHOSPHOR and SURAMAR; the `design.md` says "1% transparency with blur"); `Cursor Type` 2 in NODE only, where it equals the Parent profile's value; `Option Key Sends` 2 in SPRITE only.
- **Per theme, color-bearing:** the status bar's text color (PHOSPHOR amber, SURAMAR lavender); the rest of the status bar layout is identical.

### 5. Font size: how Cmd+- steps

All from v3.7.7 source.

- **Menu items.** "Make Text Bigger" is `+`, "Make Text Smaller" is `-`, "Make Text Normal Size" is `0` (all with Command), and "Restore Text and Session Size" is Option+Command+0 ([`MainMenu.xib#L1281-L1303`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/MainMenu/Base.lproj/MainMenu.xib#L1281-L1303)). They call `biggerFont:`, `smallerFont:` and `returnToDefaultSize:` on the front window's controller.
- **Step.** `+[iTermAdjustFontSizeHelper smallerFont:]` calls `adjustFontSizeBy:-1` ([`iTermAdjustFontSizeHelper.m#L23-L41`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Fonts/iTermAdjustFontSizeHelper.m#L23-L41)), which calls `-[PTYSession changeFontSizeDirection:]` with `-1` ([`PTYSession.m#L8719-L8759`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L8719-L8759)) → `fontTableGrownBy:` ([`FontTable.swift#L416-L427`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Fonts/FontTable.swift#L416-L427)) → `-[NSFont it_fontByAddingToPointSize:]` ([`NSFont+iTerm.m#L34-L52`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Categories/NSFont%2BiTerm.m#L34-L52)):

  ```objc
  int newSize = [self pointSize] + delta;
  if (newSize < 2) { newSize = 2; }
  if (newSize > 200) { newSize = 200; }
  ```

  So the step is **additive, 1 pt, with the sum truncated to an integer** (a size of 13.5 would go to 12, not 12.5), clamped to 2..200. No ratio, no rounding to a grid.
- **Both fonts shrink together.** `fontTableGrownBy:` applies the same delta to the ASCII font and to the non-ASCII font (when `Use Non-ASCII Font` is on; otherwise the non-ASCII font is not part of the table, `fontTableForProfile:`, [`FontTable.swift#L429-L458`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Fonts/FontTable.swift#L429-L458)). There is no minimum other than 2 pt.
- **Cmd+0.** `returnToDefaultSize:` with `resetRowsCols:NO` calls `changeFontSizeDirection:0`, which rebuilds the font table from `[self originalProfile]`, i.e. the profile as currently stored in the profile model (the merged copy for a dynamic profile), not from any earlier font of the session (`PTYSession.m#L8730-L8736`).
- **The change is per session**, unless the preference "Size Changes Affect Profile" (key `Size Changes Affect Profile`) is on. It defaults to `NO` ([`iTermPreferences.m#L943`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m#L943)) and is not set in this Mac's preferences, so Cmd+- does not touch the profile. (If it were on, `adjustProfileFontSizeBy:` would write the new size into the profile in the model; for a dynamic profile with `Rewritable`, the next rewrite would then put the changed `Normal Font` into the theme's file.)
- **Version differences.** The same three lines are in `v3.3.0` and `v3.5.0` (fetched with `git show <tag>:sources/…/NSFont+iTerm.m`), where the function built the font with `+[NSFont fontWithName:size:]` instead of copying the descriptor; the size arithmetic did not change. Older tags were not checked (unverified). The ±1 argument in `biggerFont:` and `smallerFont:` was read only in v3.7.7.
- **Key bindings.** This Mac has no `GlobalKeyMap` and no custom `NSUserKeyEquivalents`, so Cmd+0 and Cmd+- are the menu items above. The themes' `Keyboard Map` has 8 entries (option and command with arrows, delete); none binds Cmd+0 or Cmd+-.

### 6. Font size: the arithmetic per profile

Starting values from `iterm2/<theme>/profile.json` and from this Mac's "Default" in the plist.

**Four presses (Cmd+0, then Cmd+- four times):**

| Profile | `Normal Font` | After Cmd+0 | After 4 × Cmd+- | `Non Ascii Font` (used?) | Its size after 4 × Cmd+- |
|---|---|---|---|---|---|
| SPRITE Ver.2.21 | ShareTechMono-Regular 18 | 18 | 18−1−1−1−1 = **14** | JetBrainsMonoNFM-Regular 14 (yes) | 14−4 = **10** |
| NODE | ShareTechMono-Regular 18 | 18 | **14** | JetBrainsMonoNFM-Regular 14 (yes) | **10** |
| PHOSPHOR | ShareTechMono-Regular 18 | 18 | **14** | JetBrainsMonoNFM-Regular 14 (yes) | **10** |
| SURAMAR | ShareTechMono-Regular 18 | 18 | **14** | JetBrainsMonoNFM-Regular 14 (yes) | **10** |
| Default (Parent profile) | JetBrainsMonoNFM-Regular 14 | 14 | 14−4 = **10** | Monaco 12 (no: `Use Non-ASCII Font` false) | not shown; would be 12−4 = 8 |

Step by step, for the themes: 18 → 17 → 16 → 15 → 14, each a truncated integer `int(size − 1)`; their non-ASCII font: 14 → 13 → 12 → 11 → 10; for "Default": 14 → 13 → 12 → 11 → 10.

To make that size the profile's own, so that Cmd+0 lands on it (keeping the themes' 4 pt gap between text and icon fonts):

- Each theme (`iterm2/<theme>/profile.json`, then `./sync.sh push <theme>`):
  `"Normal Font": "ShareTechMono-Regular 14"` and `"Non Ascii Font": "JetBrainsMonoNFM-Regular 10"`.
- Parent profile "Default", in Settings › Profiles › Text:
  `JetBrainsMonoNFM-Regular 10` (Normal Font). Its non-ASCII font stays off.
- If the person means a smaller size only for the text and not the icons, leave `Non Ascii Font` at 14.

**Five presses (Cmd+0, then Cmd+- five times):**

| Profile | `Normal Font` | After Cmd+0 | After 5 × Cmd+- | `Non Ascii Font` (used?) | Its size after 5 × Cmd+- |
|---|---|---|---|---|---|
| SPRITE Ver.2.21 | ShareTechMono-Regular 18 | 18 | 18−1−1−1−1−1 = **13** | JetBrainsMonoNFM-Regular 14 (yes) | 14−5 = **9** |
| NODE | ShareTechMono-Regular 18 | 18 | **13** | JetBrainsMonoNFM-Regular 14 (yes) | **9** |
| PHOSPHOR | ShareTechMono-Regular 18 | 18 | **13** | JetBrainsMonoNFM-Regular 14 (yes) | **9** |
| SURAMAR | ShareTechMono-Regular 18 | 18 | **13** | JetBrainsMonoNFM-Regular 14 (yes) | **9** |
| Default (Parent profile) | JetBrainsMonoNFM-Regular 14 | 14 | 14−5 = **9** | Monaco 12 (no: `Use Non-ASCII Font` false) | not shown; would be 12−5 = 7 |

Step by step, for the themes: 18 → 17 → 16 → 15 → 14 → 13, each a truncated integer `int(size − 1)`; for "Default": 14 → 13 → 12 → 11 → 10 → 9.

To make that size the profile's own, so that Cmd+0 lands on it (keeping the themes' 4 pt gap between text and icon fonts):

- Each theme (`iterm2/<theme>/profile.json`, then `./sync.sh push <theme>`):
  `"Normal Font": "ShareTechMono-Regular 13"` and `"Non Ascii Font": "JetBrainsMonoNFM-Regular 9"`.
- Parent profile "Default", in Settings › Profiles › Text:
  `JetBrainsMonoNFM-Regular 9` (Normal Font). Its non-ASCII font stays off.
- If the person means a smaller size only for the text and not the icons, leave `Non Ascii Font` at 14.

The font strings are PostScript name plus a space plus the size, as already written in the profile files; iTerm2 also accepts non-integer sizes in the string, but the Cmd+- step would then truncate (`13.5` → 12 after one press).

At 14 pt (four presses) or 13 pt (five) the window is narrower and shorter for the same 80 × 25 cells; the repo fixes no window size, so nothing else needs to change.

## Options and recommendation

The goal: themes carry colors and what makes each theme itself; the settings the person likes everywhere live once.

**Keys that are candidates to leave out of the themes** (all four carry the same value today): `Normal Font`, `Non Ascii Font`, `Use Non-ASCII Font`, `Use Bold Font`, `ASCII Ligatures`, `Blinking Cursor`, `Blur`, `Blur Radius`, `Blink Allowed`, `Animate Movement`, `Transparency` (reconciled to one value first), `Cursor Type` (NODE only; already equal to the Parent profile's), `Option Key Sends` (SPRITE only; decide first whether the other three want it), `Keyboard Map` (needs the Parent profile to hold the 8 entries, which it does not today).

**Keys to keep in the theme profiles:** identity (`Name`, `Guid`, parent name), all colors, `Use Separate Colors for Light and Dark Mode`, the 8 Auto-swatches triggers and their two companion keys (build-owned, and they replace the Parent profile's own triggers), PHOSPHOR's and SURAMAR's status bar (its text colors differ).

### Option A: the person's Parent profile owns the shared values

- Set the values once in Settings › Profiles › "Default" (Text, Window, Terminal, Keys), then delete the keys from the four `profile.json` files and push each theme (`./sync.sh push <theme>`; the file change reloads all four and re-merges).
- The repo does not own the values: they live in each Mac's preferences, and `install.sh` cannot safely write one profile inside the `New Bookmarks` array with `defaults` (it writes whole top-level keys, and iTerm2 rewrites its preferences on quit; writing profiles from outside was not tested). A new Mac needs the same Settings steps once.
- Repo work: take the font group out of `design.md` as the *theme's* choice and state it as the Parent profile's; record the expected values in one place (for example `install.sh` or a README section); add a read-only check to `./sync.sh status` that reads `Normal Font` (and the other shared keys) from the Parent profile in the iTerm2 plist and prints an `ok` or `DIFFERS` line. Without it, nothing notices a Mac whose Parent profile is wrong. Tests build a temporary `HOME`, so the check needs a fixture plist; the current tests check only identity, palette, presets and triggers, so none breaks when keys leave the profiles.
- Risk: until the Parent profile is set, the themes take its font (here JetBrains Mono 14 and Monaco 12 unused) and no warning appears. And a missing "Default" gives the themes no settings at all (§2).

### Option B: a repo-owned shared profile

- A fifth dynamic profile (for example named `Shared`, `iterm2/shared/profile.json`, live file `DynamicProfiles/shared.json`) holds the shared keys and itself names "Default" as its parent; the themes name `Shared` as theirs. The repo owns every value, a fresh Mac needs no Settings step, and `./sync.sh status` already compares live and repo files.
- Costs: a new GUID and entry in `install.sh`, `build.py`, `sync.sh` and `status`; a profile that shows up in iTerm2's Profiles list; file-order dependence (a parent file must sort before its children; unverified) and the rule from §3 that it must name a parent; and the person's own edits in Settings to "Default" no longer reach the themes.
- It moves the font from the themes to `Shared`, not to "Default", which is not quite what was asked for.

### Option C: keep the font in each theme, edit four files

The fonts are the same in all four themes and in `design.md`; a size change today is one edit repeated four times, plus `push` each. This is the status quo, and it costs the least if the aim is only "change the size once". A small script or test could assert that the four themes agree.

### Recommendation

**Partly yes, Option A for a short list.** Move only what the person really wants everywhere and what no theme's design depends on: font size (and with it the font group, if the person accepts that `design.md` then says the Parent profile owns Share Tech Mono 18 / JetBrains Mono Nerd Font Mono 14), blur, ligatures, cursor blink and shape. Keep the triggers, colors and status bars in the themes. Add the `./sync.sh status` check for the Parent profile's values so that the missing-Parent-profile case (§2) and a fresh Mac are caught. Choose Option B instead if the person wants a new Mac to come up complete from `install.sh` alone. If only the size matters, Option C is enough.

For the font size itself, Cmd+- four times from 18 gives 14, and from the Parent profile's 14 gives 10; setting `ShareTechMono-Regular 14` / `JetBrainsMonoNFM-Regular 10` (or `JetBrainsMonoNFM-Regular 10` in the Parent profile) makes Cmd+0 land there. Five times gives 13 and 9; setting `ShareTechMono-Regular 13` / `JetBrainsMonoNFM-Regular 9` (or `JetBrainsMonoNFM-Regular 9` in the Parent profile) makes Cmd+0 land there.

## Open questions and unverified points

- **Not tested, source only.** Every iTerm2 behavior above: the merge at load, no re-merge on a Parent profile edit, the nil-prototype result for a missing parent, the rewrite that strips keys equal to the parent's, the ±1 integer step. The repo's own history agrees with two of them (the PHOSPHOR `Cursor Type` note and commit `c698081`'s "themes inherited nothing").
- Whether `./sync.sh push` of a file with unchanged content makes the watcher fire (`touch` or `cp` rewrites the file; FSEvents behavior not tested). A restart reloads for certain.
- Order dependence when a dynamic profile is another's parent (Option B).
- Font-size step in iTerm2 versions older than 3.3.0.
- Whether iTerm2 3.7.7 writes the stripped file immediately after a Settings edit or coalesces writes (`performAtomically:` batches some edits; the colors pane uses it).
- This Mac's Parent profile values come from the preferences file, which iTerm2 flushes on its own schedule; a running iTerm2 can hold newer values in memory.
- Windows Terminal: out of scope by the person's choice.

## Sources

- iTerm2 documentation: [Dynamic Profiles](https://iterm2.com/documentation-dynamic-profiles.html).
- iTerm2 source at `v3.7.7` (`SRC`):
  - [`sources/Settings/Profiles/iTermDynamicProfileManager.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m): `reallyReloadDynamicProfiles` L321, `updateDynamicProfile:` L614, `profileByMergingProfile:intoProfile:` L680, `prototypeForDynamicProfile:` L694, `addDynamicProfile:` L727, `profileDidChange:` L774, `profileForRewritingBasedOn:` L822.
  - [`sources/Settings/Profiles/ITAddressBookMgr.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m) L288-L376; [`ProfileModel.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m) L827.
  - [`sources/PTYSession/PTYSession.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m): `sharedProfileDidChange` L5946, `reloadProfile` L6070, `changeFontSizeDirection:` L8719.
  - [`sources/Fonts/iTermAdjustFontSizeHelper.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Fonts/iTermAdjustFontSizeHelper.m), [`FontTable.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Fonts/FontTable.swift), [`NSFont+iTerm.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Categories/NSFont%2BiTerm.m), [`MainMenu.xib`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/MainMenu/Base.lproj/MainMenu.xib), [`iTermPreferences.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m).
  - Older step code: `git show v3.3.0:sources/NSFont+iTerm.m`, `git show v3.5.0:sources/Categories/NSFont+iTerm.m`.
- This repo: `iterm2/<theme>/profile.json` (four files), `tools/theme.py` (`PARENT_NAME`, `build`), `iterm2/sync.sh`, `install.sh` (`PHOSPHOR_GUID`, `Default Bookmark Guid`), `themes/<theme>/design.md` (Cursor, Fonts), commit `c698081`.
- This Mac, read only: `/Applications/iTerm.app/Contents/Info` (3.7.7); `~/Library/Preferences/com.googlecode.iterm2.plist` (`New Bookmarks`, `Default Bookmark Guid`, no `GlobalKeyMap`, no `Size Changes Affect Profile`).
