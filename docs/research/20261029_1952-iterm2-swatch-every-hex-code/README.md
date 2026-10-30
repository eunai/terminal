# iTerm2: a swatch on every hex code in a line

Researched 2026-10-29. Follows [20261029_1855-iterm2-hex-color-preview](../20261029_1855-iterm2-hex-color-preview/README.md).

Sources were read at two commits:

- The tag that matches the installed app, **`v3.7.6`** = [`7ce456b9`](https://github.com/gnachman/iTerm2/tree/7ce456b98db38d3f0bafd70ffec87752e69d5d58). Links below use `T` = `https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58`.
- **`master`** = [`afce7c43`](https://github.com/gnachman/iTerm2/tree/afce7c434599935eaf52550747b97fbd12c07f04), the branch head on this date. Links use `M` = `https://github.com/gnachman/iTerm2/blob/afce7c434599935eaf52550747b97fbd12c07f04`.

## Question

The auto-swatches trigger (Change Style, class `iTermSGRTrigger`) puts a swatch on only the first hex code in each line. Why exactly? And is there a way to get a swatch on every hex code in a line automatically, without piping output through `hexswatch` (on-demand swatches)?

## Short answer

- **Why:** each trigger walks through its regex matches one at a time and runs its action on each. If the action returns `NO`, the walk for that trigger stops for the rest of the line. `SGRTrigger` always returns `false`. The commit that added it has no comment explaining why. No setting or advanced setting changes this, in 3.7.6 or on `master`.
- **Yes, within limits, with N triggers.** Each trigger gets its own "fire once" allowance per line, and one trigger stopping does not stop the others. So N Change Style triggers can share the same `hex_sgr` parameter, as long as trigger *j* matches **only** the *j*-th hex code. The regex has to match just that hex code, because the styled range is the **whole match** (`capturedRanges[0]`), not capture group 1. The workable approach counts **from the end of the line** with an unbounded lookahead ("exactly *j* more hex codes follow"). I tested it with `NSRegularExpression`, the engine iTerm2 uses. Counting from the start needs a bounded lookbehind, and that blew up (a 640-character line full of `#` took seconds per line), so don't use it.
- **Costs:** a line with up to N hex codes gets a swatch on every one. With more than N, the **last** N get swatches and the leading ones stay plain. Each swatch costs one Python RPC call, which is no more per hex code than today. Regex time grows with N times the line length. With N = 8 it ranged from about 15 µs per line (no hex codes) to about 0.76 ms (60 hex codes in 660 characters). The current single regex takes 0.4 to 10 µs. 8 is a sensible N.
- **No other route recolors existing text.** No Python API request changes a cell's style. The only trigger that fires on every match and sets colors is Highlight Text, and its colors are fixed. Filtering the whole shell's output breaks TTY detection and full-screen apps.

## Findings

### 1. How the return value stops re-firing

| Step | What happens | Source |
|---|---|---|
| Contract | `// Subclasses must override this. Return YES if it can fire again on this line.` | [`T/sources/Triggers/Trigger.h#L231-L238`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.h#L231-L238) |
| Regex compile | `NSRegularExpression regularExpressionWithPattern:regex_ options:0` (ICU, no flags) | [`T/sources/Triggers/Trigger.m#L247`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L247) |
| Match loop | It **does** walk every match: `enumerateMatchesInString:…usingBlock:` on the fast path ([`#L263-L284`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L263-L284)), and RegexKitLite's `enumerateStringsMatchedByRegex:` otherwise | [`T/sources/Triggers/Trigger.m#L342-L380`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L342-L380) |
| Stop | `if (![self performActionWithCapturedStrings:…]) { *stopEnumerating = YES; }`. This stops **this trigger's** walk only. | `Trigger.m` [`#L353-L361`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L353-L361), [`#L370-L378`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L370-L378) (master: [`#L367`, `#L384`](https://github.com/gnachman/iTerm2/blob/afce7c434599935eaf52550747b97fbd12c07f04/sources/Triggers/Trigger.m#L360-L390)) |
| Separate switch | The `stop:` out-parameter (`stopFutureTriggersFromRunningOnThisLine`) is what stops *other* triggers. `tryString:` returns it. | [`T/sources/Triggers/Trigger.m#L337`, `#L384`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L332-L385) |
| Evaluator | `for (Trigger *trigger in triggers) { BOOL stop = [trigger tryString:…]; if (stop \|\| …) break; }` | [`T/sources/Triggers/PTYTriggerEvaluator.m#L185-L210`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/PTYTriggerEvaluator.m#L185-L210) |
| SGRTrigger | Styles `s.rangeOfScreenCharsForRange(inString: capturedRanges[0])`, never sets `stop`, and ends with `return false` | [`T/sources/Triggers/SGRTrigger.swift#L115-L150`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/SGRTrigger.swift#L115-L150) (L122, L149) |

- **Why `false`:** there is no explanation anywhere.
  - `SGRTrigger.swift` is byte-identical at 3.7.6 and `master`.
  - Its history has three commits:
    - [`003d28c3`](https://github.com/gnachman/iTerm2/commit/003d28c3fc0d75657f27510de159678030645fb8) "Add SGRTrigger. Issue 9192", 2025-03-20. It already had `return false` and no comment.
    - [`b3dd6d2b`](https://github.com/gnachman/iTerm2/commit/b3dd6d2b8d), which moved the file into directories.
    - [`2729db2a`](https://github.com/gnachman/iTerm2/commit/2729db2a28), the 16th-parameter fix.
  - The motivating [issue 9192](https://gitlab.com/gnachman/iterm2/-/issues/9192) asks for SecureCRT-style regex **keyword syntax highlighting**, a use case where you would expect every match to be styled. The GitLab API reports it closed 2025-03-21.
  - For comparison, `HighlightTrigger` returns `YES` ([`T/sources/Triggers/HighlightTrigger.m#L561-L576`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/HighlightTrigger.m#L561-L576)). So do `iTermRPCTrigger` (L74) and most others. `SGRTrigger`, `InjectTrigger` (L54), `CaptureTrigger` and `StopTrigger` return no.
  - **My inference, not verified:** the reason may be that each fire is asynchronous (a promise, then `scheduleTriggerCallback`). It could also simply be an oversight.
- **No setting changes it.** The advanced settings that mention triggers are `triggerRadius` (default 3 screen lines), `allowIdempotentTriggers`, `idempotentTriggerModeRateLimit`, `maximumNumberOfTriggerCommands`, the alert/notification rate limits and `fastTriggerRegexes` ([`T/sources/Settings/iTermAdvancedSettingsModel.m#L424-L426`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Settings/iTermAdvancedSettingsModel.m#L424-L426), [`#L537-L541`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Settings/iTermAdvancedSettingsModel.m#L537-L541), [`#L903`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Settings/iTermAdvancedSettingsModel.m#L903)). None of them touches the return value. `instantTriggerCanFireMultipleTimesPerLine` ([`Trigger.h#L153`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.h#L153), [`Trigger.m#L306-L314`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L306-L314)) is a separate gate. It applies only to Instant (`partial`) triggers re-checking the same line. It is a class property, not a preference.

### 2. Workarounds within triggers

**a. One trigger per position.**

- **Each trigger has its own budget.** The match loop and its stop flag live in each `Trigger` object's own `reallyTryString:`. The evaluator moves on to the next trigger unless the *`stop:`* flag is set, and `SGRTrigger` never sets it (table above). When the profile is loaded, cached trigger objects are reused only for identical dictionaries ([`T/sources/Triggers/PTYTriggerEvaluator.m#L265-L285`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/PTYTriggerEvaluator.m#L265-L285)). Different regexes therefore give different objects.
- **The styled range is the whole match.** `capturedRanges[0]` ([`SGRTrigger.swift#L122`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/SGRTrigger.swift#L122)) becomes a grid run ([`T/sources/VT100Screen/VT100ScreenMutableState.m#L7868-L7884`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/VT100Screen/VT100ScreenMutableState.m#L7868-L7884)). A regex that consumes the earlier hex codes would therefore paint all of them in the *N*-th color. ICU has no `\K`, so the earlier hex codes may only be *asserted* (lookaround), never consumed.
- **Counting from the start (rejected).**
  - This needs `(?<=^FILL{0,m}(?:CODE FILL{0,m}){k-1})CODE`. ICU accepts that bounded lookbehind, and it gives the right answers.
  - It is pathologically slow. With 8 triggers and `m = 1000`, a 592-character line with one hex code took **2.1 ms**. A 640-character line of `## heading #abc` did not finish 5 passes in about 4 minutes, which is seconds per line.
  - Markdown headings or Claude Code output could therefore stall the session. Reject.
- **Counting from the end (works).**
  - Trigger *j* (0-based) matches a hex code followed by exactly *j* more hex codes before the end of the line. Lookahead in ICU is unbounded, and possessive `*+` stops backtracking.

    ```
    CODE = (?<![0-9A-Za-z_&#])#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])
    CAP  = (?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{6})(?![0-9A-Za-z_])     # today's regex
    U    = (?:[^#]|(?<=[0-9A-Za-z_&#])#|#(?![0-9A-Fa-f]{6}(?![0-9A-Za-z_])))   # one char that does not start a hex code
    trigger j:  CAP(?=U*+(?:CODE U*+){j}$)        # without the spaces
    ```

  - `U` can never match where a hex code starts, so the possessive quantifier never skips one.
  - Each trigger has at most one match per line, so firing once costs nothing.
  - `$` is end of input, because iTerm2 compiles with options 0 and the line string has no newline. NULs are replaced by spaces ([`Trigger.m#L340`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/Trigger.m#L340)).
- **Tested** with a compiled Swift program on this Mac (Swift 6.4, `NSRegularExpression`, options 0). For each trigger it enumerates matches and stops after the first, like `SGRTrigger`. I used the exact JSON strings in the snippet below.
  - `"bg": "#C9CFC2", "fg": "#1E211D", "x": "#464B46"` gave swatches on all three.
  - `#ABC #123456 word#111111 &#222222; ##333333 #AABBCCDD x#8C9585y` gave a swatch on `#123456` only, which matches today's regex.
  - A line with 10 hex codes gave swatches on hex codes 3 to 10, so the first two stayed plain.
  - `no codes` matched nothing.
- **Timing.** Same harness, `firstMatch` for every trigger, averaged over 200 passes, compared with today's single regex:

  | Line | N = 8 | N = 16 | today's single regex |
  |---|---|---|---|
  | 600 chars, no `#` | 15 µs | 31 µs | 1.8 µs |
  | 640 chars, `## heading #abc` repeated | 85 µs | 170 µs | 10 µs |
  | 592 chars, 1 hex code | 34 µs | 43 µs | 4 µs |
  | 200 chars, 20 hex codes | 230 µs | 434 µs | 0.5 µs |
  | 660 chars, 60 hex codes | 757 µs | 2.4 ms | 0.4 µs |

  Without the possessive `*+`, the 60-hex-code line cost 2.4 ms at N = 8 and 9.6 ms at N = 16, so keep it. iTerm2 also caps the examined text at `triggerRadius` screen lines (default 3), and it offers to turn triggers off in interactive apps when they cost more than half of token execution ([`PTYTriggerEvaluator.m#L221-L240`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/PTYTriggerEvaluator.m#L221-L240)).

**b. One trigger, many colors: not possible.** Each fire evaluates one parameter string into one `CSIParam` and applies it to one range, the whole match ([`SGRTrigger.swift#L125-L146`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/SGRTrigger.swift#L125-L146)). There is no per-subrange or per-capture styling.

**c. Other actions.**

- **Highlight Text** fires on every match (`return YES`), and it overrides `instantTriggerCanFireMultipleTimesPerLine` to YES ([`HighlightTrigger.m#L272-L274`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/HighlightTrigger.m#L272-L274)). Its colors, though, are a fixed pair taken from the parameter, not from the match (L561-L576).
  - A *finite* variant would work for a known set: one Highlight trigger per palette hex code (regex `(?i)#C9CFC2`, fixed colors). That gives swatches on every occurrence with no RPC, but it is not generic. Not tested in the app.
- **Invoke Script Function** (`iTermRPCTrigger`) fires on every match ([`iTermRPCTrigger.m#L74`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/iTermRPCTrigger.m#L74)). The Python side has nothing that can color cells (§3).
- **Inject** returns `false` and only appends bytes ([`InjectTrigger.swift#L54`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/Triggers/InjectTrigger.swift#L54)).

### 3. Python API

- `ClientOriginatedMessage` lists every request ([`T/proto/api.proto#L17-L52`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/proto/api.proto#L17-L52)): get buffer/prompt, transaction, notification, register tool, get/set profile property, list sessions, send text, create tab, split pane, get/set property, **inject**, activate, variable, saved arrangement, focus, list profiles, RPC result, restart, menu item, tab layout, broadcast domains, tmux, reorder tabs, preferences, color preset, selection, status bar, close, invoke function, list prompts, screenshot.
- **None of them writes cell styles.** `CellStyle` appears only in `LineContents.style`, which `GetBufferRequest.include_styles` fills on the **read** path ([`api.proto#L1150-L1159`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/proto/api.proto#L1150-L1159), [`#L1425-L1456`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/proto/api.proto#L1425-L1456), [`#L1525`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/proto/api.proto#L1525)).
- The request list is identical on `master`, compared by diffing the `…Request … =` lines.
- The `Session` methods closest to this are `async_inject` ([`session.py#L659`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/api/library/python/iterm2/iterm2/session.py#L659)) and `async_add_annotation` (text only, [`#L1075`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/api/library/python/iterm2/iterm2/session.py#L1075)).
- Injecting cursor moves plus SGR to repaint a hex code races with live output, as the prior research noted. There is no screen-streamer, status-bar or prompt API that mutates cells.

### 4. Shell-side automatic routes

- **Redirecting the shell's output through `hexswatch`** (for example `exec > >(hexswatch) 2>&1`, using Bash process substitution, [Bash manual](https://www.gnu.org/software/bash/manual/bash.html#Process-Substitution)) turns stdout into a pipe. Programs that check whether they write to a terminal then change behavior (color, paging, line buffering). Full-screen programs, Claude Code among them, expect a TTY. Perl also adds line buffering. **Not viable.**
- **A PTY relay between iTerm2 and the shell** would keep a TTY. It would still have to rewrite a byte stream full of cursor movement, so a hex code split across writes or redrawn in place would get no swatch or a wrong one. `script(1)` records output; it does not rewrite it (`man 1 script`: "makes a typescript of everything printed on your terminal"). tmux and similar tools add a whole layer. **Not worth it**, given that §2a works inside iTerm2.

### 5. Newer iTerm2

- On `master` at `afce7c43`, `SGRTrigger.swift` is unchanged and still returns `false`.
- The `Trigger.m`/`PTYTriggerEvaluator.m` diffs against 3.7.6 only change parameter type checks, trigger caching on reload and the local fast path for `\(matches[N])`, not the stop logic. The newest nightly tag `v20261029-nightly` (`9f2aba29`) also returns `false` (L149).
- Release notes after 3.7.6 ([`M/docs/notes-3.7.7beta1.txt`](https://github.com/gnachman/iTerm2/blob/afce7c434599935eaf52550747b97fbd12c07f04/docs/notes-3.7.7beta1.txt), [`notes-3.7.7beta2.txt`](https://github.com/gnachman/iTerm2/blob/afce7c434599935eaf52550747b97fbd12c07f04/docs/notes-3.7.7beta2.txt)) mention no change to Change Style firing.
  - 3.7.7beta2 fixes stalls from match-referencing interpolated parameters (around L149) by evaluating plain `\(matches[N])` locally.
  - `\(hex_sgr(…))` still takes the scope path ([`M/sources/Triggers/Trigger.m#L412-L423`](https://github.com/gnachman/iTerm2/blob/afce7c434599935eaf52550747b97fbd12c07f04/sources/Triggers/Trigger.m#L405-L425)).

## Recommended approach

Replace the single `Auto-swatches` trigger with 8 position triggers. All share today's parameter and the `hex_sgr.py` RPC, and only the `{j}` count differs. Generate them rather than hand-editing (a Python sketch follows the JSON). Trigger 1 handles the last hex code in a line, trigger 2 the one before it, and so on.

```json
"Triggers": [
  {
    "name": "Auto-swatches 1",
    "regex": "(?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{6})(?![0-9A-Za-z_])(?=(?:[^#]|(?<=[0-9A-Za-z_&#])#|#(?![0-9A-Fa-f]{6}(?![0-9A-Za-z_])))*+(?:(?<![0-9A-Za-z_&#])#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])(?:[^#]|(?<=[0-9A-Za-z_&#])#|#(?![0-9A-Fa-f]{6}(?![0-9A-Za-z_])))*+){0}$)",
    "action": "iTermSGRTrigger",
    "parameter": "\\(hex_sgr(hex: matches[1]))",
    "partial": false,
    "disabled": false
  },
  {
    "name": "Auto-swatches 2",
    "regex": "(?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{6})(?![0-9A-Za-z_])(?=(?:[^#]|(?<=[0-9A-Za-z_&#])#|#(?![0-9A-Fa-f]{6}(?![0-9A-Za-z_])))*+(?:(?<![0-9A-Za-z_&#])#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])(?:[^#]|(?<=[0-9A-Za-z_&#])#|#(?![0-9A-Fa-f]{6}(?![0-9A-Za-z_])))*+){1}$)",
    "action": "iTermSGRTrigger",
    "parameter": "\\(hex_sgr(hex: matches[1]))",
    "partial": false,
    "disabled": false
  }
  // … through "Auto-swatches 8" with {7}
]
```

Generator (prints the full 8-entry list):

```python
import json
CODE = r"(?<![0-9A-Za-z_&#])#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])"
CAP  = r"(?<![0-9A-Za-z_&#])#([0-9A-Fa-f]{6})(?![0-9A-Za-z_])"
U    = r"(?:[^#]|(?<=[0-9A-Za-z_&#])#|#(?![0-9A-Fa-f]{6}(?![0-9A-Za-z_])))"
print(json.dumps([{"name": f"Auto-swatches {j+1}",
                   "regex": f"{CAP}(?={U}*+(?:{CODE}{U}*+){{{j}}}$)",
                   "action": "iTermSGRTrigger",
                   "parameter": r"\(hex_sgr(hex: matches[1]))",
                   "partial": False, "disabled": False} for j in range(8)], indent=2))
```

Keep `"Triggers Use Interpolated Strings": true` and `"Enable Triggers in Interactive Apps": false`. The CLAUDE.md "Turn on or off" step would then mean toggling all 8 triggers.

**Variant:** keep today's first-match trigger as well, as a 9th trigger. A line with more than 8 hex codes then also gets a swatch on its first one. For lines with 8 or fewer, that hex code gets styled twice with the same color, which costs one extra RPC call.

## Limitations

- **Max N.** Hex codes beyond N per line, counted from the end, get no swatch. Regex cost is about N regexes per line on every line of output, and grows with N times the line length (table in §2a).
- **RPC calls.** One per swatch, as today. Each call adds a paused side effect: token execution waits for a main-queue hop that only *starts* the evaluation ([`VT100ScreenMutableState.m#L7735-L7741`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/VT100Screen/VT100ScreenMutableState.m#L7735-L7741)). The SGR is applied later through `scheduleTriggerCallback` ([`#L7751-L7757`](https://github.com/gnachman/iTerm2/blob/7ce456b98db38d3f0bafd70ffec87752e69d5d58/sources/VT100Screen/VT100ScreenMutableState.m#L7751-L7757)). A line with 8 hex codes means 8 pauses and 8 round trips.
- **Long lines.** Only the last `triggerRadius` screen lines of a long logical line are examined, so the count "from the end" covers that window only.
- **Unchanged from the prior research.** Full-screen apps stay excluded, swatches can be lost after a line scrolls off the grid before the RPC answers, and Instant mode stays off.

## Unverified points

- **Not run inside iTerm2.** The 8-trigger profile was not installed, because this task forbids changing the live profile. The regex behavior and timings come from standalone `NSRegularExpression` runs, not from iTerm2's process. The RegexKitLite path (`fastTriggerRegexes` = NO; default YES) was not tested.
- **Visible lag** from N RPC calls per line in heavy output (for example `cat` of a large palette file) was not measured.
- **Why `SGRTrigger` returns `false`:** the asynchrony explanation is my inference. The GitLab comments on issue 9192 were not read (they need a login).
- **The Highlight Text per-palette-color variant** was not tested.

## Sources

- iTerm2 source at tag `v3.7.6` (`7ce456b9`): `sources/Triggers/{Trigger.h,Trigger.m,PTYTriggerEvaluator.m,SGRTrigger.swift,HighlightTrigger.m,iTermRPCTrigger.m,InjectTrigger.swift}`, `sources/VT100Screen/VT100ScreenMutableState.m`, `sources/Settings/iTermAdvancedSettingsModel.m`, `proto/api.proto`, `api/library/python/iterm2/iterm2/session.py`: https://github.com/gnachman/iTerm2/tree/7ce456b98db38d3f0bafd70ffec87752e69d5d58
- iTerm2 source at `master` (`afce7c43`), same files, plus `docs/notes-3.7.7beta1.txt` and `notes-3.7.7beta2.txt`: https://github.com/gnachman/iTerm2/tree/afce7c434599935eaf52550747b97fbd12c07f04
- Nightly tag `v20261029-nightly` (`9f2aba29`), `sources/Triggers/SGRTrigger.swift`
- Commit history of `SGRTrigger.swift`: [`003d28c3`](https://github.com/gnachman/iTerm2/commit/003d28c3fc0d75657f27510de159678030645fb8), `b3dd6d2b`, `2729db2a`
- Issue 9192, "Syntax highlighter feature Request": https://gitlab.com/gnachman/iterm2/-/issues/9192
- Triggers docs: https://iterm2.com/documentation-triggers.html
- GNU Bash manual, Process Substitution: https://www.gnu.org/software/bash/manual/bash.html#Process-Substitution
- macOS `script(1)` man page
