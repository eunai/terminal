# iTerm2: capturing a baseline, installing it on any Mac, and restoring what was there

Researched 2026-11-11 against iTerm2 [`v3.7.7`](https://github.com/gnachman/iTerm2/releases/tag/v3.7.7) (commit [`e0025340`](https://github.com/gnachman/iTerm2/tree/e0025340b49a2fc6415f490d77bbead5d3e0583e)), the version installed on this Mac, and the iTerm2 documentation. The documentation pages are generated from the `iterm2-website` repository; the Markdown read here is at commit [`cad7eb21`](https://github.com/gnachman/iterm2-website/tree/cad7eb21ba9dd29cf1762660fd5b723b52918ee3) (2026-11-10), folder `source/_includes/3.7/`, which is what the pages at `iterm2.com/documentation-*.html` show.

Source links below use `SRC` = `https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e` and `DOC` = `https://github.com/gnachman/iterm2-website/blob/cad7eb21ba9dd29cf1762660fd5b723b52918ee3/source/_includes/3.7`.

This note builds on [the parent-profile research](../20261111_0916-default-profile-inheritance-and-font-size/README.md) (call it *the earlier note*) and does not repeat it: how a dynamic profile merges its parent's keys, the missing-parent case, and the rewrite that strips keys equal to the parent's are explained there.

**How the claims were checked.** Every claim is tagged:

- **[source]**: read in the iTerm2 source at the tag above; not run.
- **[docs]**: stated in the iTerm2 documentation.
- **[this Mac]**: read from files on this Mac, read-only (`~/Library/Preferences/com.googlecode.iterm2.plist`, its `.private` sibling, `~/Library/Application Support/iTerm2/`, `/Applications/iTerm.app`).
- **[unverified]**: inferred, or behavior of macOS rather than iTerm2; not tested.

Nothing was tested by changing iTerm2's state: no `defaults write`, no file in `DynamicProfiles/`, no Settings edit. Counts and the comparisons with built-in defaults come from a scratch script that parses the source files and the plist (outside the repo).

Terms follow [GLOSSARY.md](../../../GLOSSARY.md): **Parent profile** is the profile named "Default"; **Default profile** is the one new windows open with (PHOSPHOR); **Baseline**, **Capture** and **Pending capture** as defined there. "Ordinary profile" here means a profile stored in iTerm2's preferences (`New Bookmarks`), as opposed to a dynamic profile loaded from a file.

## Question

Seven facts the capture, approve, reset-and-install and restore commands depend on:

1. Can a dynamic profile be the parent of the themes' dynamic profiles, and under what ordering and naming rule?
2. Which mechanism can write an ordinary profile and app settings from outside iTerm2, and which should capture and install use?
3. How to back up, remove and restore the profiles already in someone's iTerm2, and what iTerm2 does with no ordinary profile.
4. Which app-wide settings this Mac has, sorted into deliberate settings, machine or session state, and secrets or personal paths; and a rule for the chosen set.
5. Where every profile key and app setting is defined and described, how many there are, what can be generated, and which keys of this Mac's Parent profile differ from iTerm2's built-in defaults.
6. What renaming `SPRITE Ver.2.21` to `SPRITE` touches.
7. What the two Claude Code triggers in this Mac's Parent profile do (`iTermEnterWorkgroupTrigger` with parameter `builtin.claudeCode`, and `iTermExitWorkgroupTrigger`), what they need, and how they would sit beside the eight Auto-swatches triggers, so the owner can decide whether the baseline includes them.

## Short answer

**1. Yes: a repo-owned baseline dynamic profile works as the themes' parent, if its file sorts first.** [docs, source]

- In one reload iTerm2 reads every file in `DynamicProfiles/` (sub-folders included), sorted by file name, then adds or updates the profiles in that order, and within a file in array order. Each child looks its parent up in the profile list at the moment the child is processed.
- So the parent's file must sort before every child's file (byte order: `baseline.json` sorts before `node.json`, `phosphor.json`, `sprite.json`, `suramar.json`), or the parent must come first in the same file's `Profiles` array. The documentation says the same ("the parent should be placed so it loads before any of its children").
- Out of order, a child is one reload behind: it merges with the parent's copy from the previous reload. On the very first load (no saved copy), it merges with nothing and iTerm2 shows an error alert.
- A change to the parent's file alone reloads every file, so in the right order all children are re-merged at once.
- Naming rule: refer to the baseline with `Dynamic Profile Parent GUID` (a fixed GUID recorded in `install.sh`). Keep `Dynamic Profile Parent Name: "Default"` as a fallback: iTerm2 tries the GUID, then the name. Give the baseline a unique name, not "Default". The baseline itself must name a parent, or it inherits from the Default profile, PHOSPHOR, which is its own child.

**2. Read with `defaults export`; write profiles as dynamic profiles; write anything in iTerm2's preferences only while iTerm2 is not running.** [source, docs, unverified where marked]

| Mechanism | Documented | Can change | Safe while iTerm2 runs | Safe while quit |
|---|---|---|---|---|
| (a) `defaults` (or the plist) | macOS tool; iTerm2 does not document writing its profiles this way | everything: profiles (add, replace, delete), the default profile, app and Advanced settings | **No** for `New Bookmarks`: iTerm2 writes its in-memory list back over it at the next flush, and every dynamic-profile reload ends in a flush. App keys persist, but when the running app applies them is unverified | **Yes** with `defaults`; editing the plist file directly risks the cfprefsd cache [unverified] |
| (b) Load settings from a custom folder | yes | the whole preferences file, replaced at launch | the folder is read only at launch | an all-or-nothing replacement: wrong tool for a partial baseline |
| (c) Python API (or the bundled `it2` binary) | yes | any property of an existing profile, any app setting, the default profile; **cannot create or delete profiles** | yes, live; needs "Enable Python API", a cookie, and the Python runtime (or `it2`) | no (needs iTerm2 running) |
| (d) Dynamic profiles only | yes | dynamic profiles only: add, replace, remove | yes (iTerm2 watches the folder) | yes |

- **Capture (read):** `defaults export com.googlecode.iterm2 -` (XML on stdout, through cfprefsd), parsed with Python's `plistlib`. It is read-only and safe while iTerm2 runs.
- **Install (write):** theme profiles stay dynamic. For the parent profile, either make it a dynamic profile (Fact 1) or write the ordinary "Default" into `New Bookmarks`. The prefs write (`New Bookmarks`, `Default Bookmark Guid`, app settings) must run with iTerm2 quit, so `install.sh` cannot do it from inside an iTerm2 window: refuse while `pgrep -x iTerm2` finds it, or run from Terminal.app.

**3. Back up the whole preferences domain plus the `DynamicProfiles` folder; restore both with iTerm2 quit. iTerm2 always keeps at least one profile, but it need not be an ordinary one.** [source, docs]

- Ordinary profiles live in `New Bookmarks`. The same array also holds iTerm2's saved merged copies of the dynamic profiles (this Mac: "Default" plus the four themes).
- iTerm2's own **Save All Profiles as JSON** and **Import JSON Profiles** are not a faithful round trip. Import only adds profiles: it keeps any GUID not already in use and gives a fresh one otherwise. It never deletes or sets the default profile, and leaves out app settings. **Export All Settings and Data** (General › Settings) is a faithful full backup, but GUI-only.
- A faithful backup is `defaults export com.googlecode.iterm2 <file>` plus a copy of `DynamicProfiles/` kept outside that folder. Restore: quit iTerm2, `defaults import`, put the folder's files back.
- With `New Bookmarks` empty, iTerm2 creates a new ordinary "Default" at launch (fresh GUID, built-in values) before it loads dynamic profiles.
- With only dynamic copies in `New Bookmarks`, no "Default" is created, and a dynamic profile can be the default profile (PHOSPHOR already is). But then a theme that names "Default" as parent finds none and inherits nothing.
- A person's other dynamic-profile files stay. A file that names no parent then inherits from the new default profile, PHOSPHOR.

**4. This Mac has 145 top-level keys besides `New Bookmarks`.** [this Mac, source]

- About 40 are app settings from the Settings window, but only about 20 differ from iTerm2's built-in defaults (iTerm2 writes many keys at their default value).
- About 95 are machine or session state: every `NoSync*` key, `NS*` and `Apple*` keys (iTerm2 writes the `Apple*` and most `NS*` ones itself at every launch), `SU*` updater keys, window frames, counters, migration flags.
- About 8 look personal or secret-like: an installation ID, a custom AI endpoint URL, a Claude Code config folder path, an Open-panel bookmark, user-content blobs. No API key, token or licence is stored in the plist; the AI key is in the Keychain (documentation).
- Rule: the chosen set is an explicit allowlist of key names held in the repo. Capture refuses `NoSync*`, `NS*`, `SU*`, `UK*`, `Apple*`, iTerm2's own sync-exempt list, and every GUID, path or data-blob key. It writes each allowlisted key's effective value. Advanced settings join the allowlist only where the baseline changes them.

**5. Defaults and descriptions can be generated for profile keys and Advanced settings; the Settings-pane labels and the app-setting descriptions need hand work.** [source, docs]

- Profile keys: iTerm2 knows 346. 324 have a built-in default (each `(Light)`/`(Dark)` color counted separately) and 22 have none (`Guid`, fonts, `Triggers`, `Keyboard Map`, the dynamic-profile keys). `+[iTermProfilePreferences descriptionForKey:]` holds a one-line English description for 323 of them.
- App settings: 218 keys in `iTermPreferences.m`; 207 have a static default and 11 are computed. The four app panes bind 137 keys in Objective-C (General 72, Appearance 38, Keys 18, Pointer 9), plus settings bound in Swift (AI, Web).
- Advanced settings: 509, each with type, default, section and description in one macro.
- Documentation: one `####` heading per documented setting, 177 across the panes.
- This Mac's "Default" differs from the built-in defaults in only three groups: 54 color keys (a Catppuccin Mocha palette), `Normal Font` = `JetBrainsMonoNFM-Regular 14` (built-in `Monaco 12`), and `Triggers` (two Claude Code workgroup triggers). The rest are equal once enums are resolved, or are values iTerm2 itself writes into every new "Default".

**6. iTerm2 identifies a dynamic profile by `Guid`; a rename is safe in iTerm2 and mostly a text change in the repo.** [source, this repo]

- After `./sync.sh push sprite` the profile is updated in place (same GUID). Open sessions follow it, and saved window arrangements, key bindings and the default profile refer to the GUID.
- What changes: `ITERM_PROFILE` in **new** shells becomes `SPRITE`, while running shells keep `SPRITE Ver.2.21`. `bash/bashrc` already accepts both.
- Repo edits: the Name in `iterm2/sprite/profile.json` (and, if wanted, in `windows-terminal/sprite/profile.json`), four tests, and three doc lines (`AGENTS.md`, `README.md`, the `bash/bashrc` comment). The presets are already named `SPRITE-*.itermcolors`.
- `SPRITE Ver.2.21` stays where it names the game screen (`GLOSSARY.md`, `design.md`, the README image's alt text, the `starship.toml` comment).

**7. The two triggers auto-enter and auto-exit iTerm2's "Claude Code" workgroup when a `claude` process starts or ends. They come from the optional Claude Code integration installer, not from stock profiles. As placed now, they do nothing in the theme windows.** [source, docs, this Mac]

- A **workgroup** is a set of sessions iTerm2 builds around the session you are in: peers that share one pane and are switched in place, plus optional splits and tabs, each with its own toolbar.
- Entering **"Claude Code"** (`builtin.claudeCode`) gives the current pane a toolbar with three peer buttons: Chat (your `claude`), Diff (`git difftool -y -x vimdiff` against a chosen git base, started once the tree has changes) and Code Review (a prompt overlay, then a second `claude` run with iTerm2's review prompt). Exiting closes the peers and restores the normal toolbar.
- The toolbelt, Session Status and the cc-status hook are separate installer steps, not part of the workgroup.
- They are **event triggers**, so no regex or screen text is involved. Enter fires on *Job Started* (`matchType` 113), Exit on *Job Ended* (114), both filtered on a process named `claude`. Exit is leader-only: a `claude` ending in a peer does not tear the workgroup down.
- **Where they come from:** stock profiles never get them. Only the integration's optional "Auto-Enter Workgroup" step (**iTerm2 › Install Claude Code Integration**) writes them, into the profiles picked there, all selected by default. iTerm2 also copies them into a newly created `tmux` profile once any profile has them. No setting switches them on.
- **What they need:** the workgroup itself, stored in the app setting `Workgroups` (on this Mac it holds `builtin.claudeCode`). Without it, entering is refused and only logged, with no message on screen. Also a process whose name or argv0 is `claude` (this Mac's Claude Code is a native binary named `claude`). They need neither the Python API, nor the Python runtime, nor the cc-status hook. The Python API serves the status display and the Code Review clippings, not the triggers.
- **Beside the Auto-swatches triggers:** order does not matter. Event triggers have an empty regex, which never matches a line, so they do not use up or block any line trigger. `Enable Triggers in Interactive Apps` gates only line triggers, not events. `Triggers Use Interpolated Strings` does not affect them.
- **But `Triggers` is merged as one key:** a dynamic profile that has its own `Triggers` replaces its parent's list whole. All four themes have the eight Auto-swatches triggers, so they do not inherit the two from "Default" or from a baseline. Today the triggers fire only in sessions that use the "Default" profile itself.

## Findings

### 1. A dynamic profile as the parent of other dynamic profiles

**Order within one reload** [source] ([`iTermDynamicProfileManager.m#L321-L381`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m#L321-L381)):

1. Collect every path from `[NSFileManager enumeratorAtPath:]` on the folder (L331). The enumerator descends into sub-folders, so `DynamicProfiles/old/x.json` is loaded too [source; recursion is the documented Foundation behavior].
2. Sort with `compare:` (L334), a literal, case-sensitive comparison of the relative paths: digits sort before upper case, and upper case before lower case.
3. Skip names starting with `.` or ending with `~` (L337-L343). Read each file in that order into one list (`loadDynamicProfilesFromFile:`, L554-L582), keeping array order within a file. A Guid seen twice, or a Guid that matches an ordinary profile, is rejected with an error (L455-L461, L566-L569).
4. **Add/update phase** (L349-L360): for each profile in that list, `updateDynamicProfile:` if a profile with that Guid is already in the model, otherwise `addDynamicProfile:`. Both merge with `prototypeForDynamicProfile:` **at that moment** (L614-L619, L727-L741).
5. **Remove phase** (L363-L372): dynamic profiles in the model whose Guid is in no file are removed.
6. The whole reload runs inside `performBlockWithCoalescedNotifications:` (L296-L306), which ends with `[self flush]`: the full in-memory profile list is written to `New Bookmarks` ([`ProfileModel.m#L1058-L1073`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L1058-L1073), [`#L1134-L1143`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L1134-L1143)).

**Parent lookup** [source] (`prototypeForDynamicProfile:`, [L694-L724](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m#L694-L724)):

- With neither parent key, the parent is the default profile (L698-L700).
- Otherwise it is `bookmarkWithGuid:` of `Dynamic Profile Parent GUID`, and **if that finds nothing**, `bookmarkWithName:` of `Dynamic Profile Parent Name` (L702-L706). Name lookup returns the first profile of that name in model order ([`ProfileModel.m#L827`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L827)).
- If both fail: error alert, and `nil` (the child inherits nothing; the earlier note covers this).
- The lookup searches the whole model, ordinary and dynamic profiles alike, so a dynamic parent is found like any other.

**The documentation agrees** [docs] ([Dynamic Profiles › Minutiae](https://iterm2.com/documentation-dynamic-profiles.html), `DOC/documentation-dynamic-profiles.md`): "Dynamic profiles are loaded in alphabetical order by filename. Within a particular file, they are loaded in the order they're listed in. This only matters if one dynamic profile references another dynamic profile as its parent; the parent should be placed so it loads before any of its children."

**The cases asked about:**

| Case | What happens | Basis |
|---|---|---|
| Parent in `baseline.json`, child in `sprite.json`, same reload | `b` < `s`: the parent is added or updated first, then the child merges with the fresh parent | source, docs |
| Parent's file sorts **after** the child's, first load ever (no saved copies) | the child is processed before the parent exists: GUID miss, then name fallback if given, else an error alert and nothing inherited | source |
| Same, any later reload or restart | iTerm2 saves the merged copies of dynamic profiles in `New Bookmarks` (this Mac: all four themes are there, each with `Is Dynamic Profile` and `Dynamic Profile Filename`) and loads them at launch before the reload ([`ITAddressBookMgr.m#L306-L331`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L306-L331), L369-L371), so the child merges with the parent's **previous** copy: one reload behind, with no error | source, this Mac |
| Only the parent's file changes | any change reloads **all** files (watcher → `somethingChanged`, L283-L294), so every child is updated again; in the right order each gets the new parent at once | source, docs ("all files in it are reloaded") |
| Parent and child in ONE file | works when the parent comes first in the `Profiles` array; it is the same list and the same order rule | source, docs |
| Parent's file malformed | that file's profiles are skipped (`loadDynamicProfilesFromFileLoggingFailure:` logs and continues, L544-L552), so the remove phase **removes the parent**; at the next reload the children fall back to the parent name, or inherit nothing. The documentation says "If any is malformed, then no changes will be processed"; the 3.7.7 source handles errors per file | source (docs disagree) |
| Settings edit to a parent marked `Rewritable` | iTerm2 rewrites the parent's file (`profileDidChangeWithGuid:` → `writeModifiedProfile:toFile:`, L787-L809, L873-L893); that is a change in the watched folder, so a reload follows and the children are re-merged. An ordinary "Default" edited in Settings reaches the themes only at the next reload (earlier note) | source; end-to-end [unverified] |

**Other details that bear on a baseline profile** [source]:

- A dynamic parent's merged copy carries `Is Dynamic Profile`, `Dynamic Profile Filename`, `Rewritable` and its own parent keys. A child has its own values for these, so `profileByMergingProfile:intoProfile:` (L680-L691) keeps the child's. A child that omitted `Rewritable` would inherit the parent's.
- There is no profile key that hides a profile from the Profiles list (no such `KEY_` in [`ITAddressBookMgr.h`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.h)), so a baseline profile is visible and selectable in menus.
- The Advanced setting `dynamicProfilesPath` (user-defaults key `DynamicProfilesPath`) moves the whole folder ("You must restart iTerm2 after modifying this setting", [`iTermAdvancedSettingsModel.m#L529`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermAdvancedSettingsModel.m#L529); `unresolvedDynamicProfilesPath`, L262-L275). It is not needed. It would also make iTerm2 rewrite `Rewritable` files in place (`atomically:NO`) in whatever folder it points to.

**Verdict.** A repo-owned baseline works as the themes' parent under these rules:

- **File:** `DynamicProfiles/baseline.json` (any name that sorts before `node.json`, `phosphor.json`, `sprite.json` and `suramar.json` under byte order, and before any person's own files that should inherit from it), or the first entry of a shared file.
- **Themes:** `Dynamic Profile Parent GUID` = the baseline's fixed GUID (new, recorded in `install.sh` like the theme GUIDs), plus `Dynamic Profile Parent Name: "Default"` as the fallback should the baseline be missing.
- **Baseline name:** unique (for example `Baseline`), so name lookups for "Default" stay unambiguous.
- **Baseline's own parent:** it must name one. With none it would merge from the default profile, PHOSPHOR, a child of the baseline: PHOSPHOR's status bar and any other keys PHOSPHOR has and the baseline lacks would then flow to SPRITE, NODE and SURAMAR. Naming `"Default"` (the ordinary profile) means any key the baseline leaves out comes from that Mac's "Default". So the baseline should list every key it means to fix.

This is Option B of the earlier note, now with the order question settled. The alternative is to keep "Default" an ordinary profile and write it into the preferences (Fact 2).

### 2. Writing an ordinary profile and app settings from outside iTerm2

**How iTerm2 holds its preferences** [source]:

- `New Bookmarks` is loaded into `ProfileModel` once, at launch ([`ITAddressBookMgr.m#L306-L311`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L306-L311)). After that the in-memory list is the truth. `flush` writes the whole list back to `New Bookmarks` ([`ProfileModel.m#L1134-L1143`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L1134-L1143)): after every dynamic-profile reload (above), every profile removal (`ITAddressBookMgr.m` L1032), and on edits from the Settings panes (`flush` calls in `ProfilesKeysPreferencesViewController.m`, `ProfilesGeneralPreferencesViewController.m`, `iTermProfilePreferences.m#L1463` and others). No code re-reads `New Bookmarks` while running.
- App settings go through `+[iTermPreferences objectForKey:]`. It reads `NSUserDefaults` on each call, after a computed value for 11 keys, and falls back to `defaultValueMap` ([`iTermPreferences.m#L1044-L1058`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m#L1044-L1058)). Some keys have "fast caches" refreshed through KVO ([L1060-L1078](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m#L1060-L1078)).
- Advanced settings are read from `NSUserDefaults` into statics (`load_<name>`, [`iTermAdvancedSettingsModel.m#L102-L125`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermAdvancedSettingsModel.m#L102-L125)), so changes from outside are seen only when reloaded, and some say they need a restart.

**(a) `defaults write` or editing the plist, including replacing `New Bookmarks`.**

- Documented? iTerm2 documents no external write of its profiles; `defaults` is the macOS tool (`man defaults`: `write`, `export domain {path | -}`, `import domain {path | -}`) [this Mac].
- While iTerm2 runs, **`New Bookmarks`: unsafe.** The running app never loads the new array, and its next flush puts its own list back [source]. In this repo that flush follows any `./sync.sh push` (a `DynamicProfiles/` change) or any profile edit in Settings. `Default Bookmark Guid`: iTerm2 writes it whenever the default profile changes (`setDefaultByGuid:`, [`ProfileModel.m#L904-L920`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L904-L920)) [source].
- While iTerm2 runs, **app setting keys:** each key is stored on its own, so an external write persists unless iTerm2 later sets the same key. Whether the running app applies it (KVO from cfprefsd), and whether the Settings window shows it, is [unverified]. Restart iTerm2 after writing.
- While iTerm2 is quit: **safe through `defaults`**, which goes through cfprefsd. Writing the plist file directly while cfprefsd holds the domain in memory can be ignored or overwritten [unverified; macOS behavior]. Use `defaults export` → edit → `defaults import`, or `defaults write com.googlecode.iterm2 "New Bookmarks" '<plist array>'`.
- Can change: everything. Add, replace and delete ordinary profiles, the default profile, app settings, Advanced settings.
- Risks:
  - A malformed array: `New Bookmarks` must be an array of dictionaries. Non-dictionaries are skipped ([`ProfileModel.m#L731-L746`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L731-L746)).
  - An empty array gets a new "Default" (Fact 3).
  - iTerm2's own clean-up on profile removal is skipped (Fact 3).
- An undocumented variant [source]: if `New Bookmarks` is a **string**, iTerm2 loads profiles from that file path in dynamic-profile format and never saves them (L312-L331; `flush`, L1138-L1142: "overridden at the command line"). It is a testing hook and is not recommended.

**(b) Load settings from a custom folder or URL** (`LoadPrefsFromCustomFolder`, `PrefsCustomFolder`).

- Documented [docs] (`DOC/documentation-preferences-general.md`, Settings section): "iTerm2 will load its settings from the specified folder or URL. After setting this, you'll be prompted when you quit iTerm2 if you'd like to save changes to the folder". "Save changes to folder when iTerm2 quits" writes changes automatically.
- What it does [source] ([`iTermRemotePreferences.m#L1553-L1659`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermRemotePreferences.m#L1553-L1659)):
  - At launch it reads `<folder>/com.googlecode.iterm2.plist`, **removes every syncable local key**, and copies in every syncable key from the folder's file (L1638-L1655).
  - "Syncable" is every key except `NoSync*`, `NS*`, `SU*`, `UK*` and a fixed list: `LoadPrefsFromCustomFolder`, `PrefsCustomFolder`, `Secure Input`, `iTerm Version`, `PreventEscapeSequenceFromChangingProfile`, `PreventEscapeSequenceFromClearingHistory`, `Coprocess MRU`, the snippets fallback and a few more (`iTermRemotePreferencesKeyIsSyncable`, [L221-L248](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermRemotePreferences.m#L221-L248)). `New Bookmarks` is syncable.
  - On quit it compares local and folder prefs (ignoring dynamic profiles, `removeDynamicProfiles:`, L1661-L1665), then saves or asks (L1768-L1868).
- iTerm2 uses this itself: **Import All Settings and Data** sets the two keys to the exported plist, relaunches, and turns them off after the import ([`ImportExport.swift#L911-L928`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/ImportExport.swift#L911-L928)).
- Verdict: a whole-preferences replacement read only at launch. A partial baseline would have to be merged into a full copy of the person's preferences first, and the setting then prompts at every quit unless it is turned off again. Not suited to capture or install. It could serve as a one-shot "apply at next launch" step, but that is [unverified] and not recommended.

**(c) The Python API** ([python-api/preferences.html](https://iterm2.com/python-api/preferences.html), [python-api/profile.html](https://iterm2.com/python-api/profile.html), [Python API Security](https://iterm2.com/python-api-auth.html)) [docs, source]:

- Needs:
  - "Enable Python API" (`EnableAPIServer`; on here [this Mac]).
  - An authenticated connection: scripts started by iTerm2 get `ITERM2_COOKIE`. Outside programs request a cookie through AppleScript (`request cookie`, `iTerm2.sdef#L255`), which needs macOS Automation permission. The alternative is "Allow all apps to connect", which needs an administrator.
  - For Python, the runtime (`~/Library/Application Support/iTerm2/uv/` exists here [this Mac]) and the `iterm2` package. The bundled `/Applications/iTerm.app/Contents/Resources/utilities/it2` binary [this Mac] speaks the same protocol (`it2 profile list | show | set`; [`it2cli/Sources/it2core/Commands/ProfileCommand.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/it2cli/Sources/it2core/Commands/ProfileCommand.swift)) without Python, but still needs the API enabled.
- Reads:
  - `ListProfiles` returns **every** known key with its effective value, built-in defaults filled in (`iTermProfilePreferences allKeys` → `jsonEncodedValueForKey:`, [`iTermAPIHelper.m#L3533-L3575`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/API/iTermAPIHelper.m#L3533-L3575)).
  - `async_get_preference` returns `iTermPreferences objectForKey:`, so the effective value too (L4024-L4031).
- Writes:
  - `SetProfileProperty` by GUID uses `iTermProfilePreferences setObject:forKey:inProfile:model:` (L2354-L2378) and works on ordinary and dynamic profiles. A `Rewritable` dynamic profile then rewrites its file.
  - `async_set_preference` accepts **any** key string with a plist-safe JSON value and calls `iTermPreferences setObject:forKey:`, which runs observers, so the change takes effect live (L4033-L4056).
  - `SetDefaultProfile` by GUID (L4058-L4069).
- Cannot: **create or delete a profile.** No such request exists in the API (no `create`/`delete` profile call in `api/library/python/iterm2/iterm2/`). Works only while iTerm2 runs.

**(d) Dynamic profiles only** [docs, source]:

- Safe at any time, picked up live.
- Can add, replace and remove dynamic profiles.
- Cannot touch ordinary profiles or app settings. The default profile can be a dynamic one, but choosing it is a prefs write (`Default Bookmark Guid`, as `install.sh` does today) or an API call.

**Recommendation**

- **Capture: read-only `defaults export com.googlecode.iterm2 -`, parsed with `plistlib`.**
  - Safe while iTerm2 runs, standard library only (as the repo's tools are), works without the API.
  - Take the ordinary profile named "Default" (no `Is Dynamic Profile` key) and the allowlisted app keys (Fact 4).
  - Caveats [unverified]: `NSUserDefaults` syncs to cfprefsd on its own schedule, so a Settings change made seconds earlier may be missing. Profile edits are flushed by the Settings panes as they happen [source].
  - The plist holds only keys that are set. A missing key means "iTerm2's built-in default", which capture can write out explicitly from the defaults in Fact 5, or leave missing.
- **Install, profiles: dynamic profiles, live.** The four themes as now; the baseline too if Fact 1's layout is chosen.
- **Install, anything in the preferences** (`New Bookmarks`, `Default Bookmark Guid`, app and Advanced settings): **only with iTerm2 quit**, through `defaults`.
  - The command must detect a running iTerm2 (`pgrep -x iTerm2`; the executable is `iTerm.app/Contents/MacOS/iTerm2` [this Mac]) and stop with a message. The person then runs it from Terminal.app or another app, since quitting iTerm2 from inside an iTerm2 window ends that window.
  - A detached helper that waits for iTerm2 to quit and then writes is possible [unverified].
  - The Python API is the only live path for app settings and the ordinary "Default"'s properties. It cannot create or delete profiles, and it needs the API setup, so it is a second choice.

### 3. Backing up, removing and restoring a person's profiles

**Where they live** [source, this Mac]:

- `New Bookmarks` (array) in the `com.googlecode.iterm2` domain. The default profile is `Default Bookmark Guid`.
- On this Mac the array has 5 entries: "Default" (ordinary, 132 keys) and the merged copies of SPRITE, PHOSPHOR, NODE, SURAMAR (147 keys each, `Is Dynamic Profile` true).
- The `com.googlecode.iterm2.private` domain holds only `NoSyncSearchHistory2`. No `Window Arrangements` key: no saved arrangements.

**iTerm2's own export and import** (Settings › Profiles › Other Actions…: "Set as Default", "Duplicate Profile", "Bulk Copy from Selected Profile…", "Save Profile as JSON…", "Save All Profiles as JSON…", "Import JSON Profiles…", [`PreferencePanel.xib#L576-L596`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Base.lproj/PreferencePanel.xib#L576-L596)) [source]:

- **Save Profile as JSON** writes the selected profile's stored dictionary through `it_jsonSafeValue` ([`ProfilePreferencesViewController.m#L1072-L1117`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/ProfilePreferencesViewController.m#L1072-L1117)). The documentation recommends it as the starting point for a dynamic profile ("remember to change the Guid") [docs].
- **Save All Profiles as JSON** writes `{"Profiles": [ … ]}` for every profile in the Settings list's data source (L905-L928, L1119-L1160). That includes the dynamic profiles' merged copies. Whether a search filter in the list narrows it is [unverified].
- **Import JSON Profiles** reads one profile or a `Profiles` array and `addBookmark:`s each as an ordinary profile (L930-L1070):
  - It keeps the file's GUID unless one is already in use, then gives a fresh one (L1001-L1003, L1033-L1035).
  - It never removes a profile and never sets the default profile.
  - It does not strip `Is Dynamic Profile` or `Dynamic Profile Filename`, so importing an exported dynamic copy may give an ordinary profile marked dynamic [unverified effect].
- **Bulk Copy from Selected Profile** copies chosen setting groups from one profile to others (`openCopyBookmarks:`, L828). It edits; it does not back up.
- **Export All Settings and Data / Import / Erase** (General › Settings) [docs, source]: an `.itermexport` archive of Python runtimes, secure settings, user defaults, the API-authorization file, Keychain passwords (opt-in), `~/.iterm2`, `~/Library/Application Support/iTerm2` (DynamicProfiles included) and scripts ([`ImportExport.swift#L445-L488`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/ImportExport.swift#L445-L488)). Import relaunches iTerm2. This is the faithful full backup iTerm2 offers, but only through the GUI.

**A faithful backup and restore for the reset-and-install command** [unverified as a procedure; built from the facts above]:

- Backup:
  - `defaults export com.googlecode.iterm2 <backup>/com.googlecode.iterm2.plist`: the whole domain as a binary plist, keeping data and date values that JSON cannot hold (this Mac has `bytes` and `datetime` values).
  - A copy of every file in `DynamicProfiles/`, sub-folders included, written **outside** that folder. iTerm2 loads sub-folders too, and CLAUDE.md already forbids backups there.
  - Optionally `com.googlecode.iterm2.private`.
  - It works while iTerm2 runs.
- Restore, with iTerm2 quit: `defaults import com.googlecode.iterm2 <backup>/com.googlecode.iterm2.plist`, then make `DynamicProfiles/` hold exactly the backed-up files. The man page says only "Writes the plist at path to domain"; whether `import` replaces the domain or merges into it is [unverified]. Try it on a scratch domain first.
- A narrower restore (profiles only) writes back `New Bookmarks` and `Default Bookmark Guid`.

**At least one profile** [source] ([`ITAddressBookMgr.m#L333-L340`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L333-L340), [`#L369-L376`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L369-L376)):

- At launch, after loading `New Bookmarks` and **before** loading dynamic profiles, a model with 0 profiles gets a new one from `setDefaultsInBookmark:`.
  - That profile is `DefaultBookmark.plist` (123 keys: `Monaco 12`, iTerm2's stock colors), plus name "Default", `xterm-256color`, login shell and the home folder as working directory (L544-L565).
  - It gets a fresh GUID (`addBookmark:` → `freshGuid`).
  - It is written back at once (`flush`).
  - So **`New Bookmarks` = `[]` brings back a stock "Default"** with a new GUID.
- If `New Bookmarks` holds only dynamic copies, the model is not empty, no "Default" is created, and the dynamic profiles become the only profiles once their files reload.
- A dynamic profile can be the default profile: the saved `Default Bookmark Guid` is re-applied after the reload when it names a dynamic profile (L369-L376). If no default is set, the first profile added becomes it ([`ProfileModel.m#L556-L558`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m#L556-L558)).
- But the themes name "Default" as parent: with no profile of that name they inherit nothing (the earlier note's missing-parent case, seen on the second Mac before `c698081`).
- iTerm2 never removes the last profile (`canRemoveProfile:` refuses below 2, [L995-L1013](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m#L995-L1013)), not even a dynamic profile whose file is gone.

**Removing profiles from outside iTerm2** skips what `+[ITAddressBookMgr removeProfile:fromModel:]` does (L1016-L1034): it removes key mappings that open the deleted GUID (`removeKeyMappingsReferringToGuid:`) and posts the deletion. After an external delete [source, unverified in effect]:

- Key bindings, hotkey or tmux settings that reference the GUID dangle.
- Per-GUID state keys stay behind (`NSWindow Frame iTerm Profile <GUID> …`, `NoSyncKeyCode0MitigationDisabled_<GUID>` [this Mac]).
- Saved arrangements and restored windows do **not** break: `sessionFromArrangement:` looks the GUID up and, if it is missing, uses the profile copy stored in the arrangement, as a divorced session ([`PTYSession.m#L2140-L2167`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L2140-L2167)).
- Keeping the existing "Default"'s GUID when its contents are replaced (or using one fixed baseline GUID on every Mac) avoids most of this.

**Other dynamic-profile files** [source]:

- Writing preferences does not touch them; they load at the next launch as before.
- After install, a file that names **no** parent inherits from the default profile, now PHOSPHOR, so PHOSPHOR's settings and colors fill its gaps. A file that names "Default" inherits the baseline.
- A file whose Guid equals an ordinary profile's is ignored with an error (L455-L461).
- Reset-and-install should list such files, include them in the backup, and leave them in place unless the person asks.

### 4. App-wide settings on this Mac

`~/Library/Preferences/com.googlecode.iterm2.plist` has **146 top-level keys**; besides `New Bookmarks`, 145 [this Mac]. Each key below was looked up in the v3.7.7 source to find what writes it [source].

**How to tell a key from its built-in default** [source]:

- **App settings:** `iTermPreferences.m` declares 218 `kPreferenceKey…` constants. 207 have a static default in `defaultValueMap` ([L721-L952](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m#L721-L952)) and 11 are computed in `computedObjectDictionary` (L1016-L1033). A computed default can differ from the static map: `TabStyleWithAutomaticOption` unset means 4 (Automatic), not the map's 0, `computedTabStyle` L1236-L1244. Compare against `objectForKey:` semantics: computed, then stored, then `defaultValueMap`.
- **Advanced settings:** 509 `DEFINE_…` macros in `iTermAdvancedSettingsModel.m`. The user-defaults key is the name with its first letter capitalized, and the macro holds the default (L102-L125).
- **Other pane-owned keys** have their own defaults: `PointerActions` → `plists/DefaultPointerActions.plist`; `ToolbeltTools` → `+[iTermToolbeltView defaultTools]`; `Custom Color Presets` → none.
- iTerm2 writes many settings at their default value (for example `HideTab`, `WindowNumber`, `EnableDivisionView` are present and equal to the default here). **Presence is not intent; compare values.** The Settings window shows the same comparison as its non-default indicator (`updateNonDefaultIndicatorVisibleForInfo:`, `AppearancePreferencesViewController.m#L158`).

**(i) Deliberate app settings** (key, value here, built-in default):

| Pane | Key | Value here | Built-in default | Differs |
|---|---|---|---|---|
| General › Magic | `EnableAPIServer` | true | false | **yes** |
| General › AI | `AIFeatureFunctionCalling`, `AIFeatureHostedCodeInterpeter`, `AIFeatureHostedFileSearch`, `AIFeatureHostedWebSearch`, `AIFeatureStreamingResponses` | true (all five) | false | **yes** |
| General › AI | `AiModel` | `gpt-5.2` | `gpt-4o-mini` | **yes** |
| General › AI | `AiMaxTokens` / `AiResponseMaxTokens` | 400000 / 128000 | 128000 / 8192 | **yes** |
| General › AI | `AITermAPI` / `AIVectorStore` | 2 (Responses) / 0 | 2 / 0 | no |
| General › AI | `AitermURL` | (withheld; see iii) | `""` | **yes** |
| General › Startup | `OpenArrangementAtStartup`, `OpenNoWindowsAtStartup` | false, false | false, false | no |
| General › Software Update | `SUEnableAutomaticChecks` | true | true | no |
| Appearance › General | `TabStyleWithAutomaticOption` | 4 (Automatic) | 4 (computed) | no |
| Appearance › General | `TabViewType`, `StatusBarPosition` | 0 (top), 0 (top) | 0, 0 | no |
| Appearance › General | `ShowMenuBarItem` | false | false | no |
| Appearance › Windows | `HideScrollbar`, `UseBorder`, `WindowNumber`, `EnableProxyIcon`, `HideMenuBarInFullscreen` | false, false, true, **true**, true | false, false, true, false, true | `EnableProxyIcon` only |
| Appearance › Tabs | `HideTab` | true | true | no |
| Appearance › Panes | `ShowPaneTitles`, `ShowPaneTitlesEvenIfOnlyOnePane`, `EnableDivisionView`, `SeparateStatusBarsPerPane` | true, **true**, true, **true** | true, false, true, false | 2 of 4 |
| Appearance › Panes | `TerminalMargin` / `TerminalVMargin` (side / top-bottom margins) | 14 / 10 | 5 / 2 | **yes** |
| Appearance › Dimming | `DimInactiveSplitPanes`, `SplitPaneDimmingAmount` | false, 0.1425 | true, 0.4 | **yes** |
| Keys (touch-bar Esc) | `HapticFeedbackForEsc`, `SoundForEsc`, `VisualIndicatorForEsc` | false ×3 | false ×3 | no |
| Pointer › Bindings | `PointerActions` (6 bindings) | the six in `DefaultPointerActions.plist` | same | no |
| Profiles › Colors › Color Presets | `Custom Color Presets` | one preset, `catppuccin-mocha` | none | **yes** |
| View › Toolbelt | `ToolbeltTools` | `["Session Status"]` | `defaultTools` | likely yes [unverified] |
| Advanced | `PreventEscapeSequenceFromClearingHistory` ("Prevent CSI 3 J from clearing scrollback history?") | false | unset | **yes** (set) |
| (install-owned) | `Default Bookmark Guid` | PHOSPHOR's GUID | first profile | written by `install.sh`; not baseline |

**(ii) State specific to this Mac or session** (key names only):

- **Every `NoSync*` key**, by iTerm2's own convention never synced:
  - Migration and backfill flags: `NoSyncAISafetyCheckProviderMigrationDone`, `NoSyncClaudeCodeAutoRequestReviewBackfilled`, `NoSyncClaudeCodeAutoSendClippingsBackfilled`, `NoSyncClaudeCodeDiffModeBackfilled`, `NoSyncClaudeCodeHooksInstalled`, `NoSyncClaudeCodeIntegrationCompleted`, `NoSyncClaudeCodeReviewSettingsCommandBackfilled`, `NoSyncClaudeCodeReviewSystemPromptCommandBackfilled`, `NoSyncDidMigrateKeyBindingFormat`, `NoSyncMigratedDynamicProfileTagToFlag`, `NoSyncRemoveDeprecatedKeyMappings`, `NoSyncWorkgroupShortcutsBackfilled`.
  - Usage flags: `NoSyncCommandHistoryHasEverBeenUsed`, `NoSyncUserHasSelectedCommand`.
  - Versions and session history: `NoSyncAllAppVersions`, `NoSyncLastOSVersion`, `NoSyncLastSystemPythonVersionRequirement`, `NoSyncLastShutdownWasClean`, `NoSyncRestoreWindowsCount`, `NoSyncLaunchExperienceControllerRunCount`.
  - Tips and reminders: `NoSyncLastTipTime`, `NoSyncNextAnnoyanceTime`, `NoSyncTipOfTheDayEligibilityBeganTime`, `NoSyncPermissionToShowTip`, `NoSyncTipsToNotShow`, `NoSyncStatusToolLastUseDate`.
  - Window and panel layout: `NoSyncFrame_SessionsPreferences`, `NoSyncFrame_SharedPreferences`, `NoSyncSavedWindowPositions`, `NoSyncToolbeltProportions`, `NoSyncWindowCornerRadiusCache`, `NoSyncWindowRestoresWorkspaceAtLaunch`, `NoSyncIgnoreSystemWindowRestoration`, `NoSyncScrollingHorizontally`.
  - Answers to warnings: `NoSyncHaveWarnedAboutUndoCloseShortcutChange`, `NoSyncOpenLinksInApp`, `NoSyncOpenLinksInApp_selection`, `NoSyncPasteImage_PasteBase64EncodedContents_SavetoTempFileandPastePath`, `NoSyncPasteImage_…_selection`, `NoSyncSuppressClipboardAccessDeniedWarning`, `NoSyncSuppressedAlertsCatalog`, `NoSyncPersistentRateLimitedUpdates`.
  - Other: `NoSyncBFPRecents`, the six `NoSyncKeyCode0MitigationDisabled_<GUID or Global>` keys.
- **Written by iTerm2 itself at every launch** (`systemPreferenceOverrides`, [`iTermPreferences.m#L556-L643`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m#L556-L643)): `AppleAntiAliasingThreshold`, `AppleSmoothFixedFontsSizeThreshold`, `AppleWindowTabbingMode`, `AppleScrollAnimationEnabled`, `ApplePressAndHoldEnabled`, `NSScrollAnimationEnabled`, `NSScrollViewShouldScrollUnderTitlebar`, `NSOverlayScrollersFallBackForAccessoryViews`, `NSAutoFillHeuristicControllerEnabled`, the five `NSAutomatic…Enabled` keys, `NSEnableWindowTabIndexing`.
- **AppKit and panel state:** `NSNavPanelExpandedSizeForOpenMode`, `NSQuotedKeystrokeBinding`, `NSRepeatCountBinding`, `NSSplitView Subview Frames NSColorPanelSplitView`, `NSToolbar Configuration com.apple.NSColorPanel`, and the ten `NSWindow Frame …` keys (four of them carry profile GUIDs). Also `kCPKSelectionViewPreferredModeKey`, `kCPKSelectionViewShowHSBTextFieldsKey` (color picker) and `findMode_iTerm` (last find mode).
- **Sparkle updater:** `SUFeedAlternateAppNameKey`, `SUFeedURL`, `SUHasLaunchedBefore`, `SULastCheckTime`, `SUSendProfileInfo`, `SUUpdateGroupIdentifier`, `SUUpdateRelaunchingMarker`.
- **Markers and migrations:** `iTerm Version`, `HotkeyMigratedFromSingleToMulti`, `ClaudeCodeTriggersInstalled`, `StatusPriorityAddedDoneAndError`, and `SuppressRestartAnnouncement` (an Advanced setting, but set by "don't ask again" on the restart-session offer).
- `Default Browser Profile Guid` (a GUID of this Mac).

**(iii) Secret-like, personal or user content** (key names only; no values here or anywhere in this note):

- `NoSyncInstallationId` (an installation identifier).
- `AitermURL` (a custom AI endpoint URL).
- `NoSyncClaudeCodeConfigDirPath` (a personal path).
- `NSOSPLastRootDirectory` (an Open-panel bookmark: encoded path).
- `NoSyncRecordedVariables` (recorded user variables).
- `Workgroups`, `CodeReviewSavedPrompts`, `StatusPriorityEntries` (data blobs holding the person's workgroup, prompt and status configuration).
- In the "Default" profile: `Working Directory` holds the home path.
- No key name suggests an API key, token, password or licence. The documentation says the AI API key lives in the Keychain ("Items stored in the macOS Keychain (such as the AI API key …)", `DOC/documentation-preferences-general.md`) [docs]. Secure settings live in `*.secureSetting` files, not in the plist [source]; there are none on this Mac.

**Proposed rule for "the chosen set of app settings":**

1. **An allowlist file in the repo** (for example `iterm2/baseline/app-settings.json`) names every key the baseline owns. Capture reads only those keys; nothing enters the baseline by being present in the plist.
2. **Hard exclusions**, refused even if listed:
   - keys starting `NoSync`, `NS`, `SU`, `UK` or `Apple`;
   - iTerm2's sync-exempt list (`iTermRemotePreferencesKeyIsSyncable`);
   - every key whose name or value is a GUID (`Default Bookmark Guid`, `Default Browser Profile Guid`, `…_<GUID>`), a path or URL (`PrefsCustomFolder`, `CustomScriptsFolder`, `DynamicProfilesPath`, `AitermURL`, `NoSyncClaudeCodeConfigDirPath`), or a data blob (`Workgroups`, `CodeReviewSavedPrompts`, `StatusPriorityEntries`, `NSOSPLastRootDirectory`).
   - `Default Bookmark Guid` stays with `install.sh`.
3. **Value captured:** the effective value (computed, then stored, then built-in default), so install can reset a Mac that differs. Capture marks which allowlisted keys equal iTerm2's default, so the settings reference can say so.
4. **Advanced settings** enter the allowlist only where the baseline sets a non-default value (here: `PreventEscapeSequenceFromClearingHistory` = false).
5. **Report, don't capture:** capture also lists any key outside the allowlist and outside the exclusions whose value differs from its default. The person decides whether to add it. That is how new iTerm2 settings come to light.

From group (i) that leaves about 20 non-default candidates for the person to choose from:

- the AI settings, if they are to travel at all (they are account-specific);
- `EnableAPIServer`, `EnableProxyIcon`, `ShowPaneTitlesEvenIfOnlyOnePane`, `SeparateStatusBarsPerPane`;
- `TerminalMargin`, `TerminalVMargin`, `DimInactiveSplitPanes`, `SplitPaneDimmingAmount`;
- `Custom Color Presets`, `ToolbeltTools`, `PreventEscapeSequenceFromClearingHistory`.

### 5. Material for the settings reference

**Where each kind of setting is defined and described:**

| Kind | Key list and default | Description | Pane and label | Count |
|---|---|---|---|---|
| Profile keys | key constants in [`ITAddressBookMgr.h`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.h) (286 `KEY_` defines, some not profile keys, such as `New Bookmarks`); defaults in `+[iTermProfilePreferences defaultValueMap]` ([L955-L1335](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermProfilePreferences.m#L955-L1335)); `keysWithoutDefaultValues` (L180-L187); a fresh "Default" from [`plists/DefaultBookmark.plist`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/plists/DefaultBookmark.plist) | `+[iTermProfilePreferences descriptionForKey:]` ([L621-L953](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermProfilePreferences.m#L621-L953)): one line per key, used for "an app tried to change …" notices; Python API docstrings ([`gen_profile.py`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/api/library/python/iterm2/gen_profile.py) → [python-api/profile.html](https://iterm2.com/python-api/profile.html)); documentation pages per Profiles tab | `defineControl:key:…` in `Profiles*PreferencesViewController.m`; labels in the `.xib` files; documentation headings | 346 known keys (324 with default + 22 without); 323 descriptions; 123 in `DefaultBookmark.plist`; 137 entries in `gen_profile.py` (136 distinct keys); bound per tab: General 18, Colors 16 (plus color wells), Text 29, Window 28, Terminal 41, Session 23, Keys 15, Advanced 2, Web (Swift) |
| App settings (General, Appearance, Keys, Pointer) | `kPreferenceKey…` constants and `defaultValueMap` / `computedObjectDictionary` in [`iTermPreferences.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m); a few pane-owned keys elsewhere (`PointerActions`, `GlobalKeyMap`, `Custom Color Presets`, `ToolbeltTools`) | no description map in source; the documentation pages; the Python API's `PreferenceKey` comments ([`preferences.py`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/api/library/python/iterm2/iterm2/preferences.py) → [python-api/preferences.html](https://iterm2.com/python-api/preferences.html)) | `defineControl:key:…` in `General/Appearance/Keys/PointerPreferencesViewController.m` (+ Swift for AI); `.xib` labels; some `displayName:` strings for the search index | 218 constants (207 static defaults, 11 computed); bound: General 72, Appearance 38, Keys 18, Pointer 9; `PreferenceKey` 93 members |
| Advanced settings | `DEFINE_<TYPE>(name, default, section, description)` in [`iTermAdvancedSettingsModel.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermAdvancedSettingsModel.m) | the macro's description (the Advanced pane shows it; the documentation calls the pane "self-documenting") | section in the macro (`SECTION_GENERAL` …) | 509 (282 bool, 74 float, 67 string, 37 int …; 2 secure, stored in files) |
| Documentation | `DOC/documentation-preferences-*.md`, published as `iterm2.com/documentation-preferences-<pane>.html` | one `####` heading per setting with a paragraph | heading text is the Settings label (approximately) | headings: General 76, Appearance 30, Keys 15, Pointer 7; Profiles General 15, Colors 14, Text 20, Window 17, Terminal 34, Session 15, Keys 9, Advanced 5, Web 3 |

**Can the table key → pane and label → built-in default → description be generated?**

- **Yes, from source, for:**
  - key → built-in default: profile `defaultValueMap` and `DefaultBookmark.plist`; app `defaultValueMap` plus the 11 computed keys; Advanced macros.
  - profile key → description (`descriptionForKey:`).
  - Advanced key → section, default and description.
  - key → pane: the view controller that binds it.
  - A parser must resolve Objective-C literals: `@(CURSOR_BOX)`, `@(PROMPT_NEVER)`, `NSColor` expressions, `TAB_STYLE_…` enums. This note's scratch script resolved simple ones and needed hand lookups for enums (for example `CURSOR_BOX` = 2, `PROMPT_NEVER` = 0, `iTermAIAPIResponses` = 2).
- **Partly:** the Settings **label**. It is in the `.xib` (the control's title, or the `relatedView` label connected by outlet). That can be extracted with an XML parse of outlet connections, but it is fiddly. Settings bound in Swift (AI, Web) need their own pass.
- **By hand:**
  - App-setting descriptions: there is no source map; match the documentation paragraph to the key by label. The Python `PreferenceKey` comments cover 93 keys.
  - Profile descriptions beyond the one-liners.
  - Readable names for enum values.
  - The repo-specific column: what the baseline sets and why.

**This Mac's Parent profile "Default": keys whose value differs from iTerm2's built-in default** [this Mac, source].

The comparison is against `DefaultBookmark.plist` first, then `defaultValueMap`. "Default" has 132 keys.

| Key (both ` (Dark)` and ` (Light)` unless noted) | Value here | Built-in default (Dark / Light) |
|---|---|---|
| `Ansi 0 Color` … `Ansi 15 Color` | 0 `#45475A`, 1 `#F38BA8`, 2 `#A6E3A1`, 3 `#F9E2AF`, 4 `#89B4FA`, 5 `#F5C2E7`, 6 `#94E2D5`, 7 `#A6ADC8`, 8 `#585B70`, 9 `#F37799`, 10 `#89D88B`, 11 `#EBD391`, 12 `#74A8FC`, 13 `#F2AEDE`, 14 `#6BD7CA`, 15 `#BAC2DE` | 0 `#14191E`, 1 `#B43C2A`, 2 `#00C200`, 3 `#C7C400`, 4 `#2744C7`, 5 `#C040BE`, 6 `#00C5C7`, 7 `#C7C7C7`, 8 `#686868`, 9 `#DD7975`, 10 `#58E790`, 11 `#ECE100`, 12 `#A7ABF2`, 13 `#E17EE1`, 14 `#60FDFF`, 15 `#FFFFFF` |
| `Foreground Color` | `#CDD6F4` | `#DCDCDC` / `#101010` |
| `Background Color` | `#1E1E2E` | `#15191F` / `#FAFAFA` |
| `Bold Color` | `#CDD6F4` | `#FFFFFF` / `#101010` |
| `Cursor Color` / `Cursor Text Color` | `#F5E0DC` / `#1E1E2E` | `#FFFFFF` / `#000000` (Dark), `#000000` / `#FFFFFF` (Light) |
| `Selection Color` / `Selected Text Color` | `#585B70` / `#CDD6F4` | `#B3D7FF` / `#000000` |
| `Link Color` | `#89DCEB` | `#328EEE` |
| `Badge Color` | `#ED4124` at 50% | `#FAA6A6` / `#BE1E1E` at 50% |
| `Cursor Guide Color` | `#CDD6F4` at 7% | `#60CDF0` / `#85C5DA` at 25% |
| `Match Background Color` | `#FEFB52` | yellow (calibrated 1, 1, 0) |
| `Normal Font` | `JetBrainsMonoNFM-Regular 14` | `Monaco 12` |
| `Triggers` | 2 triggers: `iTermEnterWorkgroupTrigger`, `iTermExitWorkgroupTrigger` (Claude Code workgroup; see Fact 7) | none |

- The 54 color keys use the same values in both modes; they match the Catppuccin Mocha palette, the name of this Mac's only custom color preset (inference).
- **Present but equal once resolved:** `Cursor Type` 2 = `CURSOR_BOX`; `Prompt Before Closing 2` false = `PROMPT_NEVER` (0); `Jobs to Ignore` (`rlogin`, `ssh`, `slogin`, `telnet`, the list `ProfileModel` writes when migrating, `ProfileModel.m#L478`).
- **Written by `setDefaultsInBookmark:` into every new "Default":** `Terminal Type` `xterm-256color`, `Description` "Default", `Working Directory` (a personal path, value withheld).
- **Identity:** `Guid`.
- Everything else in the profile equals the built-in default, including `Non Ascii Font` `Monaco 12`, `Use Non-ASCII Font` false and `Use Bold Font` true (the earlier note's values).

### 6. Renaming `SPRITE Ver.2.21` to `SPRITE`

**What identifies a dynamic profile** [source]:

- The `Guid`: reload matches old and new by Guid and updates in place (`profileWithGuid:inArray:`, `updateDynamicProfile:` → `setBookmark:withGuid:`, L353-L358, L614-L619).
- `Name` is display text, and also what these use:
  - `ITERM_PROFILE`, set from the profile's name when a session **starts** (`env[@"ITERM_PROFILE"] = _profile[KEY_NAME]`, [`PTYSession.m#L3607`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L3607));
  - parent lookup by name (`Dynamic Profile Parent Name`);
  - the `SetProfile=` escape sequence, which takes a profile name [unverified for 3.7.7; documented in Escape Codes].
- The default profile, key bindings, hotkey windows, saved arrangements and per-profile window frames all use the GUID.

**Effect on a running iTerm2** [source, unverified end to end]:

- `./sync.sh push sprite` with the new Name triggers a reload. The profile keeps its GUID, its model entry is replaced, and sessions using it re-apply it (earlier note: `reloadBookmarks` → `reloadProfile`), so a title that shows the profile name updates.
- Running shells keep `ITERM_PROFILE=SPRITE Ver.2.21` in their environment until they exit. New shells get `SPRITE`.
- Saved arrangements find the profile by GUID ([`PTYSession.m#L2152-L2167`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L2152-L2167)) and do not break.
- No profile on this Mac names `SPRITE Ver.2.21` as its parent (all four themes and "Default" were checked) [this Mac].

**What a rename touches in this repo** (`git grep 'SPRITE Ver.2.21'`) [this repo]:

| File | Line | Change |
|---|---|---|
| [`iterm2/sprite/profile.json`](../../../iterm2/sprite/profile.json) | 396 `"Name": "SPRITE Ver.2.21"` | → `"SPRITE"`; then `./sync.sh push sprite` |
| [`windows-terminal/sprite/profile.json`](../../../windows-terminal/sprite/profile.json) | 5 `"name"` | optional: Windows Terminal picks the prompt by `WT_PROFILE_ID` (GUID), not by name |
| [`bash/bashrc`](../../../bash/bashrc) | 14 (comment), 21 `SPRITE \| "SPRITE Ver.2.21")` | none needed: already accepts both; keep the old name so open shells keep SPRITE's prompt; update the comment |
| [`tests/sync.test.sh`](../../../tests/sync.test.sh) | 246 | expected Name |
| [`tests/prompt.test.sh`](../../../tests/prompt.test.sh) | 65, 68 | both names are already tested; keep both |
| [`tests/install.test.sh`](../../../tests/install.test.sh) | 53 | Windows Terminal profile list (if the Windows name changes); sort order stays PHOSPHOR, SPRITE, SURAMAR |
| [`tests/windows-terminal.test.sh`](../../../tests/windows-terminal.test.sh) | 61, 115, 375, 379 | only if the Windows name changes |
| [`AGENTS.md`](../../../AGENTS.md) (CLAUDE.md links to it) | 24 | "is `SPRITE Ver.2.21` (or `SPRITE`)" |
| [`README.md`](../../../README.md) | 70 | menu name |
| `iterm2/sprite/SPRITE-*.itermcolors` | — | none: presets are named after the theme |
| `GLOSSARY.md` 28, `themes/sprite/design.md` 5 and 13, `themes/sprite/starship.toml` 3, `README.md` 12 (image alt text) | — | none: these name the game screen, not the profile |
| `docs/decisions.md`, earlier research notes | — | none: historical records |

The GUIDs in `install.sh` (`SPRITE_GUID`, `SPRITE_WT_GUID`) do not change.

### 7. The two Claude Code triggers in the Parent profile

**The trigger dictionaries** [this Mac] (the `Triggers` key of the ordinary profile "Default", read with `defaults export com.googlecode.iterm2 -`; they hold no path or secret):

```json
[
  {
    "action": "iTermEnterWorkgroupTrigger",
    "contentregex": "",
    "disabled": false,
    "eventParams": { "jobName": "claude" },
    "matchType": 113,
    "parameter": "builtin.claudeCode",
    "partial": false,
    "regex": ""
  },
  {
    "action": "iTermExitWorkgroupTrigger",
    "contentregex": "",
    "disabled": false,
    "eventParams": { "jobName": "claude", "leaderOnly": true },
    "matchType": 114,
    "parameter": "",
    "partial": false,
    "regex": ""
  }
]
```

They match exactly what the installer builds (`makeEnterWorkgroupTrigger` / `makeExitWorkgroupTrigger`, [`ClaudeCodeOnboarding.swift#L3141-L3167`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/ClaudeCode/ClaudeCodeOnboarding.swift#L3141-L3167)) [source]. "Default" has no `Enable Triggers in Interactive Apps` or `Triggers Use Interpolated Strings` key, so both take their built-in defaults: true and false ([`iTermProfilePreferences.m#L1282-L1283`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermProfilePreferences.m#L1282-L1283)) [this Mac, source].

**What a workgroup is** [docs] ([Workgroups](https://iterm2.com/documentation-workgroups.html), `DOC/documentation-workgroups.md`):

- "A Workgroup is a set of related sessions that iTerm2 builds from a single one … *entering* the Workgroup spawns all of its sessions at once, and *exiting* it closes them again and leaves your original (main) session running."
- The sessions are **peers**, which share one pane like tabs inside it, plus optional **splits** and **tabs**. Each has its own toolbar.
- Workgroups are defined in **Settings › Arrangements › Workgroups**, entered from **Shell › Workgroups**, or entered by the Enter/Exit Workgroup triggers.
- In source, a workgroup is a JSON-encoded `[iTermWorkgroup]` stored in the app setting **`Workgroups`** ([`iTermWorkgroupModel.swift#L73-L87`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/iTermWorkgroupModel.swift#L73-L87), [`iTermUserDefaults.m#L52`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermUserDefaults.m#L52)) [source]. That is the data-blob key Fact 4 puts in group (iii). On this Mac it holds one workgroup, `builtin.claudeCode`, named "Claude Code", with sessions Chat (root), Diff (peer) and Code Review (peer) [this Mac].

**What the "Claude Code" workgroup does** [source, docs]:

- Despite the `builtin.` prefix, it is no longer built in. It is ordinary user data that the installer adds; the ID keeps the old prefix "for backward compatibility" ([`ClaudeCodeWorkgroupTemplate.swift#L10-L38`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/ClaudeCodeWorkgroupTemplate.swift#L10-L38)).
- Its layout is the "Coding Agent + Diff + Code Review" preset ([`WorkgroupPresets.swift#L78-L134`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/WorkgroupPresets.swift#L78-L134)):

| Session | Kind | Command | Toolbar | Mode |
|---|---|---|---|---|
| Chat | main (the session `claude` started in) | none: keeps what was running | peer switcher, Git Status, Auto-Request Review When Idle (off by default) | regular |
| Diff | peer | `git difftool -y -x vimdiff \(gitBase)`; per file `… -- \(file)` | peer switcher, Changed File Selector, Git Base Selector (default `HEAD`), back/forward navigation | diff: waits until the working tree has changes before running |
| Code Review | peer | `claude \(codeReviewPrompt) --append-system-prompt-file '…' --settings '…'` (iTerm2's bundled review settings and the Code Review System Prompt from Settings › General › AI › Prompts) | peer switcher, Reload, Auto-Send Clippings When Idle (off by default) | code review: a prompt overlay first, then the command |

**What the person sees** [docs, source]:

- **On entering:** the pane running `claude` gets a workgroup toolbar with three buttons, Chat, Diff and Code Review. Clicking one, or `⌥⇧⌘1`–`3`, or `⌥⌘[` / `⌥⌘]`, swaps the visible session in place.
  - The two peers are created hidden in the same pane. Diff runs vimdiff once changes exist; Code Review asks for a review instruction and then runs a second `claude`.
  - Review findings can go to the workgroup's shared Clippings panel. The documentation says that path uses the Python API.
- **On exiting:** the peers close, the main session keeps running, and its normal toolbar returns.
- **Not part of the workgroup:**
  - the toolbelt and Session Status tool (a separate installer step; this Mac's `ToolbeltTools` = `["Session Status"]` comes from it);
  - the cc-status hook in Claude Code's `settings.json` (a separate step);
  - iTerm2's AI chat.

**What fires each trigger** [source, docs]:

- `matchType` 113 = `iTermTriggerMatchTypeEventJobStarted` and 114 = `iTermTriggerMatchTypeEventJobEnded` ([`ITAddressBookMgr.h#L595-L623`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.h#L595-L623)). They are **event** triggers: `regex` is empty and no screen text is matched.
- The documentation's trigger table says: "A process matching the job filter enters [leaves] the foreground-job ancestry chain. Job: process name to watch for (case-insensitive). Required." ([Triggers › Event Triggers](https://iterm2.com/documentation-triggers.html), `DOC/documentation-triggers.md`).
- In source:
  - The session pushes each new foreground-job ancestry, from the process table and not from shell integration, into the event evaluator (`applyForegroundJobAncestors:`, [`PTYSession.m#L8279-L8285`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L8279-L8285)).
  - The evaluator compares it with the previous ancestry and fires Job Started for names that appeared and Job Ended for names that left (`handleAncestorDelta`, [`iTermEventTriggerEvaluator.swift#L272-L294`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/iTermEventTriggerEvaluator.swift#L272-L294)).
  - A trigger without `jobName` is skipped; the name comparison ignores case (`fireJobAncestryTriggers`, L300-L320).
  - Ancestor names are each process's argv0, or else its name, lowercased; the walk stops at the login shell ([`iTermProcessInfo.swift#L424-L440`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/ProcessInfo/iTermProcessInfo.swift#L424-L440)).
  - On this Mac `claude` is a native arm64 executable named `claude`, and running Claude Code processes show as `claude` in `ps` [this Mac].
- **Enter** (`EnterWorkgroupTrigger.swift`, [L16-L46](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/EnterWorkgroupTrigger.swift#L16-L46), L114-L129):
  - It enters the workgroup whose ID is the parameter. It does nothing if the session is already in a workgroup or is being restored into one ([`PTYSession.m#L27008-L27048`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m#L27008-L27048)).
  - The controller refuses, and only logs, when no workgroup has that ID, when the session is a non-leader member, a floating pane, or a pane of a tmux older than 3.2. A trigger never shows a refusal message ([`iTermWorkgroupController.swift#L93-L117`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/iTermWorkgroupController.swift#L93-L117), L461-L467).
- **Exit** (`ExitWorkgroupTrigger.swift`, [L36-L71](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/ExitWorkgroupTrigger.swift#L36-L71)): it leaves the active workgroup. With `leaderOnly` it does so only when it fires in the main session, so a peer's own `claude` ending (the Code Review peer runs `claude` and inherits the profile's triggers) does not tear the group down (L40-L48; `PTYSession.m` L27050).

**Where they come from** [source, docs]:

- **Not in stock profiles.** `DefaultBookmark.plist` has no `Triggers` key, and `setDefaultsInBookmark:` adds none (Fact 3).
- The only code that writes these dictionaries is the Claude Code integration:
  - **iTerm2 › Install Claude Code Integration** has optional steps: Enable Python API, Install Hook, Show Toolbelt, Install Workgroup, Auto-Enter Workgroup ([`ClaudeCodeOnboarding.swift#L40-L95`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/ClaudeCode/ClaudeCodeOnboarding.swift#L40-L95); docs: [Claude Code Integration](https://iterm2.com/claude-code-integration.html), `DOC/documentation-claude-code.md`).
  - The **Auto-Enter Workgroup** step shows a profile picker with **every profile pre-selected**. It adds both triggers to each chosen ordinary profile and to each chosen dynamic profile marked `Rewritable`, which includes all four themes. For a dynamic profile not marked `Rewritable`, it offers "Mark Rewritable & Install" (`doInstallTriggers`, L2857-L3117).
  - **tmux profile:** when tmux integration first creates its `tmux` profile (a copy of the default profile), iTerm2 adds the two triggers to it if any eligible profile already has them (L499-L560).
  - **Uninstall** (iTerm2 › Uninstall Claude Code Integration) removes them from every ordinary and every `Rewritable` dynamic profile (L353-L416).
- No setting turns them on. The app-setting flag `ClaudeCodeTriggersInstalled` is only a cache: it is true when **every** eligible profile has both triggers (L440-L470, L566-L571). On this Mac it is false, because the four `Rewritable` themes lack them [this Mac, source]. Its only effects are that the installer shows the Auto-Enter step as not done and that the menu counts the integration as present (`ClaudeCodeIntegrationMenuController.swift#L338-L342`).
- When or how they reached this Mac's "Default" (for example, the picker with the themes deselected, or before the themes existed) is [unverified].

**What they need to work** [source, this Mac]:

| Requirement | Needed? | Basis |
|---|---|---|
| The `builtin.claudeCode` workgroup in the app setting `Workgroups` | **yes**: without it, entering is refused and only logged ("no usable workgroup") | source |
| A foreground process whose argv0 or name is `claude` | yes | source; this Mac's `claude` qualifies |
| A session using the profile that holds the triggers | yes (see inheritance below) | source |
| Python API (`EnableAPIServer`), Python runtime, cc-status hook, Claude Code plugin | **no** for the triggers and the workgroup. The installer requires the Python API before its other steps, the hook feeds Session Status, and the documentation says Code Review → Clippings uses the API | source, docs |
| Shell integration | no: the ancestry comes from the process table | source |
| tmux ≥ 3.2 (only for panes of a tmux integration session) | yes, if in tmux | source |
| `git` and `vimdiff` (Diff peer), `claude` (Code Review peer) | for the peers' commands, not for the triggers | source |

**Inheritance: the themes do not get these triggers** [source, this Mac]:

- A dynamic profile merges its parent key by key. A key the child has replaces the parent's value whole (`profileByMergingProfile:intoProfile:`, [`iTermDynamicProfileManager.m#L680-L691`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m#L680-L691)).
- Every theme has its own `Triggers` (the eight Auto-swatches triggers, `iTermSGRTrigger`), so its merged copy holds exactly those eight and not the two from "Default" [this Mac: `New Bookmarks`].
- Today the Claude Code triggers act only in a session opened with the "Default" profile itself. New windows open with PHOSPHOR.
- A baseline that carried them would act the same way: they would reach no theme window.

**Coexisting with the eight Auto-swatches triggers in one `Triggers` list** [source, plus one Foundation check on this Mac]:

- **Two evaluators, one list:** the session hands the whole `Triggers` array to both the line evaluator and the event evaluator (`PTYSession.m#L19954-L19955`).
  - The event evaluator keeps only event triggers, grouped by event type in array order (`loadFromProfileArray`, [`iTermEventTriggerEvaluator.swift#L159-L185`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/iTermEventTriggerEvaluator.swift#L159-L185)).
  - The line evaluator keeps every non-browser trigger, events included, and tries each on every line in array order ([`PTYTriggerEvaluator.m#L186-L208`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/PTYTriggerEvaluator.m#L186-L208), L265-L297).
  - An event trigger's regex is `""` ([`Trigger.m#L83`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/Trigger.m#L83)). It is compiled with `NSRegularExpression`, the default "fast" path (`fastTriggerRegexes` = YES, `iTermAdvancedSettingsModel.m` L904; `Trigger.m` L252-L255). On this Mac `[NSRegularExpression regularExpressionWithPattern:@"" …]` returns nil (checked with a JavaScript for Automation one-liner, outside iTerm2), so the trigger never matches a line and never sets the stop flag.
- **Order:** it does not matter. Line triggers run in array order and stop early only when a trigger's action asks to stop. The two event triggers are never matched against lines, and they fire only on their own events. Putting them after the eight keeps the Auto-swatches positions unchanged in the Settings list, which is purely cosmetic.
- **Once per line:** the Change Style once-per-line limit belongs to each line trigger. An event trigger neither uses up nor blocks any Auto-swatches trigger's match on a line.
- **`Enable Triggers in Interactive Apps`:** it gates only the line evaluator while the alternate screen is active (`triggerEvaluatorShouldUseTriggers:`, [`VT100ScreenMutableState.m#L7893-L7898`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/VT100Screen/VT100ScreenMutableState.m#L7893-L7898)). Job events go through the separate event evaluator and are not affected by it.
- **`Triggers Use Interpolated Strings`** (true in the themes): Enter's parameter is used as a literal workgroup ID and Exit takes none, so neither is affected.
- **`isIdempotent`:** both triggers report idempotent. Re-entering an active workgroup does nothing.

**Repo consequences** [this repo, inference; not run]:

- `iterm2/build.py` / `tools/theme.py` write the themes' whole `Triggers` key from `auto-swatches/triggers.json` (`TRIGGER_KEYS`, `tools/theme.py` L32-L33, L139-L141). Any Claude Code trigger in a theme's `profile.json` is replaced at the next build unless it is in that shared file.
- If the person runs iTerm2's Auto-Enter step with the themes selected (they are `Rewritable`), iTerm2 rewrites the live `DynamicProfiles/<theme>.json`. Then:
  - `./sync.sh status` reports DIFFERS;
  - a pull's trigger extraction would carry the two triggers into `auto-swatches/triggers.json`, and from there into every theme;
  - iTerm2's Uninstall would later strip them from the live files again (it edits `Rewritable` dynamic profiles).
- Putting them into `auto-swatches/triggers.json` by hand would mix them into the Auto-swatches feature. The CLAUDE.md steps "Turn on or off" (sets `disabled` on all triggers) and "Remove from the repo" (deletes `auto-swatches/`) would then also affect them.

**Verdict.**

- **Leave them out of the baseline.**
  - In a Parent profile or baseline they reach no theme window, because the themes' own `Triggers` replaces the inherited list.
  - They depend on the `Workgroups` app setting, a data blob the capture rule excludes (Fact 4). On a Mac without the integration they would silently do nothing.
  - They belong to iTerm2's own optional integration, which installs, checks and uninstalls them per profile and per Mac.
- **To have auto-enter in theme windows,** choose one of these:
  - (a) run **iTerm2 › Install Claude Code Integration** on each Mac. The workgroup is created there, and the Auto-Enter step can target the themes, after which the repo must take the change in with a pull.
  - (b) let the repo own them in the themes' `Triggers`, through a shared triggers source separate from Auto-swatches, and also ensure the `Workgroups` entry exists, by the installer's Install Workgroup step or a deliberate decision to allowlist `Workgroups`.
- Both are decisions for the owner. Neither is needed for the baseline.

## Open questions and unverified points

- **Not tested, source only:** all reload-order behavior in Fact 1, including:
  - the "one reload behind" case;
  - the malformed-file case, where the documentation disagrees with the source;
  - the rewrite-then-reload loop for a `Rewritable` baseline.
- **Whether a running iTerm2 applies an external `defaults write` of an app setting** (KVO from cfprefsd), and whether iTerm2 writes the whole preferences domain again on quit. Restarting after a write avoids the question.
- **`defaults import` semantics** (replace the domain or merge) are not stated by the man page. Test on a scratch domain before relying on it for restore.
- **Direct plist edits and cfprefsd:** the claim that edits to the file can be lost while cfprefsd caches the domain is general macOS behavior, not checked here.
- **Save All Profiles as JSON with a search filter**, and the effect of importing a JSON profile that still carries `Is Dynamic Profile`.
- **`ToolbeltTools` default:** `+[iTermToolbeltView defaultTools]` was not read, so whether `["Session Status"]` is a change is open.
- **Settings-pane labels** for the reference: extracting them from `.xib` outlets was not attempted. The 137 and 172 bound-key counts cover Objective-C view controllers only; Swift-bound settings (AI, Web) are not counted.
- **`SetProfile=` escape sequence** takes a name; not looked up in the 3.7.7 source.
- **Timing of capture:** a Settings change made moments before `defaults export` may not have reached cfprefsd yet.
- **Running the installer from inside iTerm2:** a helper that waits for iTerm2 to quit, writes the preferences and relaunches it is plausible (iTerm2's own import relaunches itself) but not designed or tested here.
- **Fact 7, not run in iTerm2:**
  - that the triggers enter and exit the workgroup as the source reads;
  - that a Claude Code installed through npm (argv0 `node`) would not match `jobName` `claude`;
  - that, with Advanced setting `fastTriggerRegexes` off, the older RegexKitLite path also never matches an empty regex (only the default `NSRegularExpression` path was checked);
  - how the two triggers reached "Default" on this Mac;
  - the effect of a pull after iTerm2 writes them into a theme file.
- Windows Terminal: out of scope, as in the earlier note.

## Sources

- iTerm2 source at `v3.7.7` (`SRC`):
  - [`sources/Settings/Profiles/iTermDynamicProfileManager.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/iTermDynamicProfileManager.m): `pathsToWatch` L136-L169, `unresolvedDynamicProfilesPath` L262, `somethingChanged` L283, `reloadDynamicProfiles` L296, `reallyReloadDynamicProfiles` L321-L381, `profilesInFile:` L383-L536 (Guid conflict L455), `loadDynamicProfilesFromFile…` L544-L582, `updateDynamicProfile:` L614, `profileByMergingProfile:` L680, `prototypeForDynamicProfile:` L694-L724, `addDynamicProfile:` L727, `removeDynamicProfile:` L743, `profileDidChangeWithGuid:` L787, `writeModifiedProfile:` L873.
  - [`sources/Settings/Profiles/ITAddressBookMgr.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.m): `init` L288-L385, `setDefaultsInBookmark:` L544, `canRemoveProfile:` L995, `removeProfile:` L1016; [`ITAddressBookMgr.h`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ITAddressBookMgr.h) key constants (L38-L42, L361-L365).
  - [`sources/Settings/Profiles/ProfileModel.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Profiles/ProfileModel.m): `addBookmark` default L556, `rawData` L726, `load:` L731, `freshGuid` L751, `bookmarkWithName:` L827, `setDefaultByGuid:` L904, `performBlockWithCoalescedNotifications:` L1058, `flush` L1134.
  - [`sources/Settings/iTermPreferences.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermPreferences.m): `systemPreferenceOverrides` L556, `initializeUserDefaults` L696, `defaultValueMap` L721, `computedObjectDictionary` L1016, `objectForKey:` L1052, `setObject:forKey:` L1080, `computedTabStyle` L1236.
  - [`sources/Settings/iTermProfilePreferences.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermProfilePreferences.m): `keysWithoutDefaultValues` L180, `descriptionForKey:` L621, `defaultValueMap` L955.
  - [`sources/Settings/iTermAdvancedSettingsModel.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermAdvancedSettingsModel.m): `DEFINE_BOILERPLATE` L102, `dynamicProfilesPath` L529.
  - [`sources/Settings/iTermRemotePreferences.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/iTermRemotePreferences.m): `iTermRemotePreferencesKeyIsSyncable` L221, `copyRemotePrefsToLocalUserDefaultsPreserving:` L1553, `applicationWillTerminate` L1768.
  - [`sources/Settings/ImportExport.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/ImportExport.swift): `exportAll` L95, `importAll` L124, entities L445, `UserDefaultsImporterExporter` L903.
  - [`sources/Settings/ProfilePreferencesViewController.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/ProfilePreferencesViewController.m): `removeProfile:` L696, `openCopyBookmarks:` L828, JSON export L905 and L1072-L1160, import L930-L1070; [`Base.lproj/PreferencePanel.xib`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Settings/Base.lproj/PreferencePanel.xib) L576-L596.
  - [`sources/API/iTermAPIHelper.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/API/iTermAPIHelper.m): `apiServerSetProfileProperty:` L2339, `apiServerListProfiles:` L3533, preferences L4000-L4069; [`api/library/python/iterm2/iterm2/preferences.py`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/api/library/python/iterm2/iterm2/preferences.py), [`profile.py`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/api/library/python/iterm2/iterm2/profile.py), [`gen_profile.py`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/api/library/python/iterm2/gen_profile.py); [`iTerm2.sdef`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/iTerm2.sdef) L255; [`it2cli/`](https://github.com/gnachman/iTerm2/tree/e0025340b49a2fc6415f490d77bbead5d3e0583e/it2cli).
  - [`sources/PTYSession/PTYSession.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/PTYSession/PTYSession.m): `sessionFromArrangement:` L2140, `ITERM_PROFILE` L3607.
  - Workgroups and the Claude Code integration (Fact 7): [`sources/Triggers/EnterWorkgroupTrigger.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/EnterWorkgroupTrigger.swift), [`ExitWorkgroupTrigger.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/ExitWorkgroupTrigger.swift), [`iTermEventTriggerEvaluator.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/iTermEventTriggerEvaluator.swift) (L159, L272, L300), [`PTYTriggerEvaluator.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/PTYTriggerEvaluator.m) (L146, L186, L265), [`Trigger.m`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Triggers/Trigger.m) (L68-L107, L252); [`sources/Workgroups/ClaudeCodeWorkgroupTemplate.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/ClaudeCodeWorkgroupTemplate.swift), [`WorkgroupPresets.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/WorkgroupPresets.swift), [`iTermWorkgroup.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/iTermWorkgroup.swift), [`iTermWorkgroupModel.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/iTermWorkgroupModel.swift), [`iTermWorkgroupController.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/Workgroups/iTermWorkgroupController.swift); [`sources/ClaudeCode/ClaudeCodeOnboarding.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/ClaudeCode/ClaudeCodeOnboarding.swift), [`ClaudeCodeIntegrationMenuController.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/ClaudeCode/ClaudeCodeIntegrationMenuController.swift); [`sources/ProcessInfo/iTermProcessInfo.swift`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/sources/ProcessInfo/iTermProcessInfo.swift) L405-L440; `PTYSession.m` L8279, L19954, L27008, L27050; `VT100ScreenMutableState.m` L7893; `iTermUserDefaults.m` L31, L52.
  - [`plists/DefaultBookmark.plist`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/plists/DefaultBookmark.plist), [`plists/DefaultPointerActions.plist`](https://github.com/gnachman/iTerm2/blob/e0025340b49a2fc6415f490d77bbead5d3e0583e/plists/DefaultPointerActions.plist).
- iTerm2 documentation (`DOC`, published at iterm2.com): [Dynamic Profiles](https://iterm2.com/documentation-dynamic-profiles.html); Settings pages [General](https://iterm2.com/documentation-preferences-general.html), [Appearance](https://iterm2.com/documentation-preferences-appearance.html), [Keys](https://iterm2.com/documentation-preferences-keys.html), [Pointer](https://iterm2.com/documentation-preferences-pointer.html), [Advanced](https://iterm2.com/documentation-preferences-advanced.html), Profiles [General](https://iterm2.com/documentation-preferences-profiles-general.html), [Colors](https://iterm2.com/documentation-preferences-profiles-colors.html), [Text](https://iterm2.com/documentation-preferences-profiles-text.html), [Window](https://iterm2.com/documentation-preferences-profiles-window.html), [Terminal](https://iterm2.com/documentation-preferences-profiles-terminal.html), [Session](https://iterm2.com/documentation-preferences-profiles-session.html), [Keys](https://iterm2.com/documentation-preferences-profiles-keys.html), [Advanced](https://iterm2.com/documentation-preferences-profiles-advanced.html), [Web](https://iterm2.com/documentation-preferences-profiles-web.html); [Python API: preferences](https://iterm2.com/python-api/preferences.html), [profile](https://iterm2.com/python-api/profile.html); [Python API Security](https://iterm2.com/python-api-auth.html); [Workgroups](https://iterm2.com/documentation-workgroups.html), [Claude Code Integration](https://iterm2.com/claude-code-integration.html), [Triggers](https://iterm2.com/documentation-triggers.html) (`DOC/documentation-workgroups.md`, `DOC/documentation-claude-code.md`, `DOC/documentation-triggers.md`).
- This Mac, read only: `~/Library/Preferences/com.googlecode.iterm2.plist` (key names, the values listed above, `New Bookmarks`), `~/Library/Preferences/com.googlecode.iterm2.private.plist` (key names), `~/Library/Application Support/iTerm2/` (`DynamicProfiles/` with the four theme files, `uv/`), `/Applications/iTerm.app/Contents/MacOS/iTerm2`, `/Applications/iTerm.app/Contents/Resources/utilities/it2`, `man defaults`.
- This repo: `iterm2/sprite/profile.json`, `windows-terminal/sprite/profile.json`, `bash/bashrc`, `install.sh` (GUIDs, `Default Bookmark Guid`), `tools/theme.py` (`PARENT_NAME`), the tests listed in Fact 6, commit `c698081`.
