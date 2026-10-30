# iTerm2: previewing `#RRGGBB` hex codes in terminal output

Researched 2026-10-29 against iTerm2 `master` at commit
[`afce7c43`](https://github.com/gnachman/iTerm2/tree/afce7c434599935eaf52550747b97fbd12c07f04)
and the iterm2.com documentation. Installed locally: iTerm2 3.7.6, Python API server enabled
(`defaults read com.googlecode.iterm2 EnableAPIServer` → `1`).

Source links below use `SRC` = `https://github.com/gnachman/iTerm2/blob/afce7c434599935eaf52550747b97fbd12c07f04`.

## Question

Can iTerm2 spot 6-digit hex color codes such as `#AABBCC` in terminal output and show the color right away, as a swatch, a colored highlight, a background tint or a preview? Short `#RGB` codes are out of scope.

## Short answer

- **iTerm2 has no built-in feature for this.** No docs page, release note or source file describes hex-code color previews. A feature request for exactly this ("rainbow-mode") is closed as [issue 9457](https://gitlab.com/gnachman/iterm2/-/issues/9457). The reason it was closed is not public; see Open questions.
- **Highlight Text triggers can't do it.** Their color is a fixed fg/bg pair chosen in a color well, and capture groups are never read into it.
- **A Change Style (SGR) trigger plus a small Python API function can do it inside iTerm2.** The Change Style trigger takes SGR codes as its parameter, including 24-bit `48:2:1:R:G:B`, and that parameter goes through backreference/interpolated-string expansion. With "Triggers Use Interpolated Strings" on, the parameter can call a registered Python RPC that turns `matches[1]` into SGR. Catch: this trigger styles **only the first match per line** (it returns `false`, which means "can't fire again on this line"). It is also asynchronous and only recolors lines still on the visible grid. Not tested end to end.
- **The most reliable route is a shell-side pipe filter.** It rewrites `#AABBCC` into the same text wrapped in `ESC[48;2;R;G;Bm … ESC[49m`. iTerm2 renders 24-bit SGR and has advertised `COLORTERM=truecolor` since the 3.1 series. It works for every match on a line, in scrollback, with no daemon. The downside is that you have to pipe output through it (`cat file | hexswatch`).

## Findings

### 1. Built-in feature

- The trigger action list has no hex/color-preview action ([Triggers docs](https://iterm2.com/documentation-triggers.html)).
- Searching the source tree for `swatch` turns up only the color picker, settings UI swatches (`NSImage it_imageForColorSwatch`, used to draw the Highlight trigger's color wells: `SRC/sources/Triggers/HighlightTrigger.m`, `imageForColor:`), the session-status `#rrggbb` parser and the tab-status trigger. None of them scans terminal output for hex codes.
- The release notes in `docs/notes-3.7*.txt` and on [iterm2.com/downloads](https://iterm2.com/downloads) mention "color swatch" only in an emoji skin-tone rendering fix (`SRC/docs/notes-3.7.txt`, around line 1378).
- [GitLab issue 9457](https://gitlab.com/gnachman/iterm2/-/issues/9457), "[Feature Request] Support rainbow-mode to highlight hex colors in terminal output", was opened 2021-01-27 and closed 2021-03-04. The reporter suggested that "if iterm2 triggers could access the matched pattern … a single trigger could be configured to adjust the background color for any matched RGB code." (Issue body fetched from the GitLab REST API.)

### 2. Triggers

**JSON shape (verified in source).** A trigger dictionary uses these keys (`SRC/sources/Triggers/Trigger.m#L21-L34`): `regex`, `action` (the Objective-C/Swift **class name**), `parameter` (a string or number), `partial` (the "Instant" checkbox), `disabled`, `name`, `matchType`, plus a few others. The profile keys are `"Triggers"`, `"Triggers Use Interpolated Strings"` and `"Enable Triggers in Interactive Apps"` (`SRC/sources/Settings/Profiles/ITAddressBookMgr.h#L351-L353`). Their defaults are `NO`, `YES` (interactive apps) and `NO` (smart-selection interpolation) (`SRC/sources/Settings/iTermProfilePreferences.m#L1282-L1284`). `action` is resolved with `NSClassFromString` (`Trigger.m#L67-L77`). Class names, cross-checked against the Python API's `_name()` values (`SRC/api/library/python/iterm2/iterm2/triggers.py`): `HighlightTrigger`, `iTermSGRTrigger` (Change Style), `iTermRPCTrigger` (Invoke Script Function), `AnnotateTrigger`, `iTermInjectTrigger` (not checked).

**Regex engine.** Matching uses RegexKitLite or `NSRegularExpression`, chosen by the `fastTriggerRegexes` advanced setting (`Trigger.m#L346-L389`). Both are ICU, so bounded lookbehind is available.

**Regex for exactly 6 hex digits:**

```
(?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{6})(?![0-9A-Za-z_])
```

- `(?<![0-9A-Za-z_&#])`: rejects `word#123456`, `&#123456;` (an HTML entity) and `##123456`.
- `(?![0-9A-Za-z_])`: rejects 8-digit `#AABBCCDD` and `#abcdefg`.
- `#ABC` can't match because 6 hex digits are required.
- I tested the same pattern in Perl (see §5). Perl and ICU agree on these constructs, but I have not run it inside iTerm2.

**Action by action:**

| Action | Can the color come from the match? | Evidence |
|---|---|---|
| Highlight Text (`HighlightTrigger`) | **No.** The parameter is a fixed `"{#fg,#bg}"` string edited with two color wells (`paramIsTwoColorWells` → YES). `performAction…` passes `[self colorsPreservingColorSpace:NO]`, never the captured strings. | `SRC/sources/Triggers/HighlightTrigger.m#L228-L230`, `#L343-L347`, `#L561-L575` |
| Change Style (`iTermSGRTrigger`) | **Yes, indirectly.** The parameter goes through `paramWithBackreferencesReplaced(...)`, then is split on `;` and `:` into CSI params and applied to the match range. Its help text lists `48:2:1:R:G:B` / `38:2:1:R:G:B`. Legacy `\1` gives the hex text, but SGR needs decimal R;G;B, so a converter (a Python RPC called from an interpolated string) is needed. Added in the 3.6 series ("Added a new trigger that lets you modify any stylistic attribute of text by using SGR codes", [downloads](https://iterm2.com/downloads)). | `SRC/sources/Triggers/SGRTrigger.swift#L115-L150` |
| Invoke Script Function (`iTermRPCTrigger`) | It passes `trigger.captured_strings`, `trigger.captured_ranges`, `trigger.input` and `trigger.line_number` to a registered Python function and fires for every match (returns YES). The Python side, though, has no API to recolor cells (§3). | `SRC/sources/Triggers/iTermRPCTrigger.m#L17-L20`, `#L64-L79` |
| Annotate (`AnnotateTrigger`) | The text can include `\1`, so a note can say "#AABBCC". Annotations are text popovers with no color. Skipped in the alternate screen. | `SRC/sources/Triggers/AnnotateTrigger.m#L45-L67` |
| Inject Data | Inserts bytes "into the input stream" as if the program printed them. It can't restyle text that is already drawn; it only appends new output at the cursor. | [Triggers docs](https://iterm2.com/documentation-triggers.html) |
| Highlight Line, Make Hyperlink, Set Tab Status, … | Fixed colors, or nothing to do with cell color. | [Triggers docs](https://iterm2.com/documentation-triggers.html) |

**Interpolated parameters can call script functions.**
- The [Scripting Fundamentals docs](https://iterm2.com/documentation-scripting-fundamentals.html) say: "An interpolated string is a string of text that contains embedded function calls or references to variables", and "As a function call is a valid expression, these may also go in interpolated strings". They also mention "the `matches` array passed to Triggers' interpolated strings."
- In source, a parameter that is not purely `\(matches[N])`/`\(line)` is classified as `requiresScope` (`SRC/sources/Triggers/TriggerInterpolatedParameter.swift#L10-L37`) and evaluated through `iTermSwiftyStringWithBackreferencesEvaluator` with `matches` in context (`Trigger.m#L423-L440`, `#L468-L490`).
- There are no built-in hex or string-conversion functions; the only built-ins are `iterm2.alert`, `iterm2.count`, `iterm2.get_string` and `iterm2.move_tab_to_window` ([Scripting Fundamentals](https://iterm2.com/documentation-scripting-fundamentals.html)). So the converter has to be a Python RPC.

**Change Style fires once per line.** `Trigger.h` documents that `performActionWithCapturedStrings` should "Return YES if it can fire again on this line" (`SRC/sources/Triggers/Trigger.h#L231`). The match loop sets `*stopEnumerating = YES` when it returns NO (`Trigger.m#L364-L368`, `#L381-L385`), and `SGRTrigger` returns `false` (`SGRTrigger.swift#L149`). Result: on a line like `fg #AAAAAA bg #BBBBBB`, only `#AAAAAA` is styled. (This is read from source; I have not observed it in the app.)

### 3. Python API

- **Nothing sets a cell's foreground or background color.** The `Session` methods include `async_get_screen_contents`, `get_screen_streamer`, `async_send_text`, `async_inject`, `async_set_profile_properties`, `async_add_annotation`, `async_invoke_function` and so on. None of them recolors a range (`SRC/api/library/python/iterm2/iterm2/session.py`; [Session reference](https://iterm2.com/python-api/session.html)).
- **Annotations.** `Session.async_add_annotation(range: CoordRange, text: str)` "Adds an annotation" (`session.py#L1146-L1166`). It holds text only, so it could show e.g. `rgb(170, 187, 204)` but not a swatch.
- **Screen streamer.** `get_screen_streamer` ([Screen reference](https://iterm2.com/python-api/screen.html)) reads contents only. It can find hex codes but can't paint them.
- **`async_inject(data)`** feeds bytes as if they came from the program (`session.py#L745`). In theory a script could inject save-cursor, CUP to the match, the SGR, the text again and restore-cursor. That races with live output and breaks once the line scrolls. Not recommended, and not tested.
- **RPC registration.** `@iterm2.RPC` plus `await fn.async_register(connection)`, with an optional `timeout` ([Registration reference](https://iterm2.com/python-api/registration.html); `registration.py#L215`). A registered RPC can be invoked from a trigger and, per the Scripting Fundamentals docs, from interpolated strings. This is what makes the Change Style + RPC combination work.
- Daemons go in `~/Library/Application Support/iTerm2/Scripts/AutoLaunch` ([Running scripts](https://iterm2.com/python-api/tutorial/running.html); the page spells it `ApplicationSupport`).

### 4. Smart Selection / context menu

- Rule keys are `regex`, `notes`, `precision` (`very_low` … `very_high`) and `actions` (`SRC/sources/Settings/SmartSelectionController.m#L26-L36`). Each action is `{title, action, parameter}` with an integer `action` (`SRC/sources/Settings/ContextMenuActionPrefsController.m#L20-L22`). The values are 0 Open File, 1 Open URL, 2 Run Command, 3 Run Coprocess, 4 Send Text, 5 Run Command in Window, 6 Copy (`ContextMenuActionPrefsController.h#L16-L24`).
- "A cmd-click on text matching a smart selection rule will invoke the first rule". Right-click puts matching rules' actions into the context menu. Legacy parameters support `\0`–`\9`, `\d`, `\u`, `\h`, `\n`, `\\`. Interpolated mode exposes `matches[i]` ([Smart Selection docs](https://iterm2.com/documentation-smart-selection.html)).
- Run Command output goes to the Script Console, not the terminal ([Smart Selection docs](https://iterm2.com/documentation-smart-selection.html)). So the only on-demand preview path is **Run Command in Window** (action 5), which runs a command in a new window that could print a swatch.
- If a profile sets `"Smart Selection Rules"`, that list **replaces** the defaults (`rules ? rules : defaultRules`, `SmartSelectionController.m#L282-L286`). A dynamic profile adding one rule would need to copy the defaults from `SRC/plists/SmartSelectionRules.plist` too.
- Smart Selection is a cmd-click preview, not an automatic one. I have not tested whether the new window stays open after its command exits.

### 5. Outside iTerm2: shell filter

- **Truecolor support.** The 3.1-series release notes include "Set COLORTERM=truecolor to advertise 24-bit capability" ([iterm2.com/downloads](https://iterm2.com/downloads)). The Change Style help text documents `48:2:1:R:G:B` as a "24-bit background color" (`SGRTrigger.swift`). The [escape-codes page](https://iterm2.com/documentation-escape-codes.html) documents only iTerm2's proprietary codes. It also adds "dual-mode" 24-bit colors, `CSI 38:12:Rl:Gl:Bl:Rd:Gd:Bd m`, with separate light and dark triples, which a swatch doesn't need.
- **Filter.** The recommended snippet below is tested in this shell (Perl 5.34, macOS system perl). `#464B46`, `#c9cfc2` and `(#1E211D)` were wrapped; `#ABC`, `#AABBCCDD`, `word#123456`, `&#123456;` and `x#8C9585y` were left alone.
- **Existing tools (not first-party).** `bat`, `grc` and Emacs `rainbow-mode` exist, but I did not check their docs here, so I make no claim about whether they preview hex colors. Issue 9457 names Emacs rainbow-mode as the inspiration.

### 6. Limitations (from source, unless noted)

- **One line at a time.** Triggers match one line at a time. Normally they run on newline or cursor movement. For long lines, only the last 3 wrapped lines are examined by default, set by an Advanced Setting ([Triggers docs](https://iterm2.com/documentation-triggers.html)).
- **Instant (`partial: true`).**
  - It fires on a partial line, rate-limited to every 0.5 s (`SRC/sources/Triggers/PTYTriggerEvaluator.m#L18-L19`).
  - Once an Instant trigger has fired on a line, it is skipped for the rest of that line, including the final newline pass (`Trigger.m#L313-L325`). The exception is triggers that override `instantTriggerCanFireMultipleTimesPerLine`; `HighlightTrigger` does (`HighlightTrigger.m#L272-L274`), `SGRTrigger` does not.
  - So keep `partial` off for this use.
- **Interactive apps (vim, less).**
  - Triggers run in the alternate screen only when "Enable Triggers in Interactive Apps" is on (`SRC/sources/VT100ScreenMutableState.m#L7893-L7898`). It defaults to YES, and iTerm2 offers to disable it when triggers slow things down (`PTYTriggerEvaluator.m#L222-L240`).
  - Restyled cells are ordinary grid cells, so a full-screen app that redraws will overwrite them. This is inferred, not tested.
  - Annotate skips the alternate screen entirely.
- **Async RPC.**
  - Evaluating a parameter that needs scope briefly pauses token execution. The pause ends as soon as evaluation has started (`VT100ScreenMutableState.m#L7964-L7972`).
  - The RPC result arrives later. The SGR is then applied with `currentGrid gridRunFromRange:relativeToRow:` (`VT100ScreenMutableState.m#L8101-L8116`), so a line that has already scrolled off the mutable grid is probably not recolored. This is inferred, not tested.
  - The release notes for 3.7.7beta2 mention stalls and tmux freezes from match-referencing interpolated parameters (`SRC/docs/notes-3.7.7beta2.txt`). Those are fixed only for the plain `\(matches[N])` form; a function call still takes the scope path.
- **Performance.** Every regex runs on every line in that profile. Trigger time is measured, and iTerm2 nags when triggers cost more than half of token execution (`PTYTriggerEvaluator.m#L222-L240`).
- **Shell filter.** It only affects output you pipe through it. It sets `49` (default background) after each code, which drops a background color the input had already set there. It can't see output from full-screen apps.

## Recommendation

**Primary: a shell filter.** It is deterministic, styles every match, survives in scrollback, needs no daemon and matches the repo's "shell does the work" setup. It could go in `bash/bashrc` below the interactive guard.

```bash
# hexswatch: tint each #RRGGBB with its own color (24-bit SGR).
# Usage: hexswatch file...   |   cmd | hexswatch
hexswatch() {
  perl -pe '
    BEGIN { $| = 1 }  # unbuffered, so `tail -f | hexswatch` streams
    s{(?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})(?![0-9A-Za-z_])}{
      my ($r, $g, $b) = map { hex } ($1, $2, $3);
      my $fg = (0.299*$r + 0.587*$g + 0.114*$b) > 140 ? "38;2;0;0;0" : "38;2;255;255;255";
      "\e[48;2;$r;$g;${b};${fg}m#$1$2$3\e[39;49m"
    }ge
  ' "$@"
}
```

Example: `hexswatch iterm2/palette.json`. The text keeps its fixed black or white foreground for legibility. It does not follow the SPRITE palette, because a swatch has to show the literal color.

**Optional, automatic but experimental: Change Style trigger + Python RPC.** Use it only if you want hex codes tinted in all output with no piping, and can accept that only the first code per line gets tinted.

1. Add the daemon `~/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py`:

   ```python
   #!/usr/bin/env python3
   import iterm2

   async def main(connection):
       @iterm2.RPC
       async def hex_sgr(hex):
           r, g, b = (int(hex[i:i + 2], 16) for i in (0, 2, 4))
           fg = "38:2:1:0:0:0" if 0.299*r + 0.587*g + 0.114*b > 140 else "38:2:1:255:255:255"
           return f"48:2:1:{r}:{g}:{b};{fg}"
       await hex_sgr.async_register(connection)

   iterm2.run_forever(main)
   ```

2. Add these keys to the profile in `iterm2/sprite.json`. `build-iterm.py` only rewrites color keys, so they survive. Then run `./sync.sh push`:

   ```json
   "Triggers Use Interpolated Strings": true,
   "Triggers": [
     {
       "name": "hex color swatch",
       "regex": "(?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{6})(?![0-9A-Za-z_])",
       "action": "iTermSGRTrigger",
       "parameter": "\\(hex_sgr(hex: matches[1]))",
       "partial": false,
       "disabled": false
     }
   ]
   ```

   `"Triggers Use Interpolated Strings"` applies to every trigger in the profile. The profile has no other triggers today.

**Do not use** Highlight Text: its color is fixed. Annotate gives text only.

## Open questions and unverified points

- **Not run inside iTerm2:** the trigger JSON, the RPC daemon, the once-per-line behavior of Change Style, and what happens after a line scrolls. All of these come from reading source at `afce7c43` (master, later than the installed 3.7.6). Behavior in 3.7.6 may differ.
- **Issue 9457:** the comments and the reason for closing need GitLab login (the API returns 401 for notes), so the maintainer's response is unknown.
- **RPC from interpolated trigger parameters:** I didn't find a doc page that explicitly shows a user RPC called from a *trigger* parameter. It is inferred from "function calls … may also go in interpolated strings" plus the evaluator code path. The default RPC timeout was not checked.
- **`iTermInjectTrigger`:** the class name is unverified (I didn't open its `@objc` attribute).
- **Smart Selection Run Command in Window:** whether the window persists after the command exits is not verified.
- **Third-party tools:** not evaluated.

## Sources

- iTerm2 Triggers docs: https://iterm2.com/documentation-triggers.html
- Smart Selection docs: https://iterm2.com/documentation-smart-selection.html
- Scripting Fundamentals (interpolated strings, functions): https://iterm2.com/documentation-scripting-fundamentals.html
- Proprietary escape codes: https://iterm2.com/documentation-escape-codes.html
- Python API, Session: https://iterm2.com/python-api/session.html
- Python API, Screen: https://iterm2.com/python-api/screen.html
- Python API, Registration (RPC): https://iterm2.com/python-api/registration.html
- Python API, running scripts / AutoLaunch: https://iterm2.com/python-api/tutorial/running.html
- Release notes (Change Style trigger in 3.6 series; COLORTERM=truecolor in 3.1 series): https://iterm2.com/downloads
- Source at `afce7c43`:
  - `sources/Triggers/SGRTrigger.swift`, `HighlightTrigger.m`, `Trigger.m`, `Trigger.h`, `iTermRPCTrigger.m`, `AnnotateTrigger.m`, `PTYTriggerEvaluator.m`, `TriggerInterpolatedParameter.swift`
  - `sources/VT100ScreenMutableState.m`
  - `sources/Settings/Profiles/ITAddressBookMgr.h`, `sources/Settings/iTermProfilePreferences.m`
  - `sources/Settings/SmartSelectionController.m`, `ContextMenuActionPrefsController.{h,m}`, `plists/SmartSelectionRules.plist`
  - `api/library/python/iterm2/iterm2/{session,triggers,registration}.py`
  - `docs/notes-3.7*.txt`
  - Base: https://github.com/gnachman/iTerm2/tree/afce7c434599935eaf52550747b97fbd12c07f04
- Feature request "rainbow-mode": https://gitlab.com/gnachman/iterm2/-/issues/9457
