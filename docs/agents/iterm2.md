# iTerm2 panes

Read this guide before you open, brief or close an iTerm2 pane, and before you decide where an implementer runs. Panes open only when `ITERM_SESSION_ID` is set. Each pane is a split of a pane already on screen, of one of three types:

- **Implementer pane**: a Claude session where an Opus implementer changes code, configuration, tooling or tests and runs its own Codex review loop.
- **Review pane**: where one Codex review runs as the interactive Codex CLI, below its implementer pane, so the user watches it live.
- **Research pane**: a Claude session that researches and writes its own report ([research-pane.md](research-pane.md)).

`it2` is iTerm2's CLI, in `/Applications/iTerm.app/Contents/Resources/utilities/`. A session id is the part of `ITERM_SESSION_ID` after the colon, `${ITERM_SESSION_ID#*:}`. In the coordinator's session that id is the **main pane**. An implementer reads the main pane's id from its brief, and its own pane's id from its own `ITERM_SESSION_ID`.

## Layout

Panes group by type around the main pane:

```text
+-----------+-----------------+-----------------+
| main      | Implementer 1   | Implementer 2   |
+-----+-----+-----------------+-----------------+
| R 1 | R 2 | Codex review 1  | Codex review 2  |
+-----+-----+-----------------+-----------------+
```

Panes appear as they open; heights are schematic.

| Pane                     | Splits                      | Flag         | Profile    | Name                     | List variable          |
| ------------------------ | --------------------------- | ------------ | ---------- | ------------------------ | ---------------------- |
| First implementer        | the main pane               | `--vertical` | `PHOSPHOR` | `Implementer: <branch>`  | `user.paneImplementer` |
| Further implementer      | the newest implementer pane | `--vertical` | `PHOSPHOR` | `Implementer: <branch>`  | `user.paneImplementer` |
| Review (per implementer) | its own implementer's pane  | none         | `PHOSPHOR` | `Codex review: <branch>` | `user.paneReview`      |
| First research           | the main pane               | none         | `NODE`     | `Research: <blurb>`      | `user.paneResearch`    |
| Further research         | the newest research pane    | `--vertical` | `NODE`     | `Research: <blurb>`      | `user.paneResearch`    |

`--vertical` puts the new pane to the right; no flag puts it below. Each implementer gets its own column, and [Concurrency](agent-workflow.md#concurrency) caps how many run, so no column opens past that cap. Research panes form a row below main.

A split divides only the pane it starts from. The research row therefore spans the main pane's width, not the whole window.

## Pane functions

Each shell command starts a new shell, so include this block in every command that runs `it2`. Its first line puts `it2` on `PATH` when the shell lacks it:

```bash
command -v it2 >/dev/null || PATH="$PATH:/Applications/iTerm.app/Contents/Resources/utilities"

# it2_split <profile> <pane-to-split> [--vertical]
# prints: Created new pane: <pane-id>
it2_split() {
  local profile=$1 target=$2; shift 2
  if [ -n "$profile" ] && it2 profile list | cut -f2 | grep -qx "$profile"; then
    it2 session split "$@" --session "$target" --profile "$profile"
  else
    it2 session split "$@" --session "$target"
  fi
}

# pane_list <variable> add|drop <pane-id>, with MAIN set to the main pane's id
pane_list() {
  local ids
  ids=$(it2 session get-var "$1" --session "$MAIN" 2>/dev/null | tr -d '"' | tr ' ' '\n' \
    | grep -Fx -f <(it2 session list | cut -f1) | grep -vFx "$3")
  [ "$2" = add ] && ids="$ids"$'\n'"$3"
  it2 session set-var "$1" "$(echo $ids)" --session "$MAIN"
}
```

**Profiles.** Each type prefers the iTerm2 profile the layout table names. `it2_split` passes `--profile` only when that profile exists; otherwise, or with an empty name, the pane opens with the default profile.

**Pane list.** The main pane holds one session variable per type, each a quoted, space-separated list of open pane ids, newest last: `user.paneImplementer`, `user.paneReview` and `user.paneResearch`. Whoever opens or closes a pane updates its list with `pane_list`, which also drops every id that `it2 session list` no longer shows. The newest pane of a type is the last id in its variable.

## Open a pane

1. Split the pane the layout table names, with the type's profile and flag, and read the new pane's id from `Created new pane: <pane-id>`:

   ```bash
   it2_split <profile> <pane-to-split> [--vertical]
   ```

2. Return keyboard focus to your own pane. The split moves focus to the new pane, and the user's typing would land in its launch command (a real run failed with exit 127). The id is positional, with no `--session`:

   ```bash
   it2 session focus ${ITERM_SESSION_ID#*:}
   ```

3. Name the pane with the table's pattern, and record it:

   ```bash
   it2 session set-name "<name>" --session <pane-id>
   pane_list <list variable> add <pane-id>
   ```

A review pane then runs the commands in "Review pane". A Claude pane (implementer or research) starts as follows.

## Start Claude in a pane

1. Run the type's launch command, with `<checkout>` the directory the type names:

   ```bash
   it2 session run "cd <checkout> && claude -n '<name>' <flags>" --session <pane-id>
   ```

2. Read the pane (`it2 session read --session <pane-id>`). If the folder trust dialog shows, check that it names `<checkout>`, then choose the option that trusts the folder: `it2 session send $'\x1b[B' --session <pane-id>` moves down one option and `it2 session send $'\r' --session <pane-id>` confirms. Read the pane after each key.

Done when the pane shows Claude's input prompt and the mode line `auto mode on`, the launch mode of both Claude pane types.

Then find the pane's session name with `ListAgents` and send the brief with `SendMessage`.

## Implementer pane

Only an agent that changes code, configuration, tooling or tests runs in an implementer pane. Doc edits, git chores and exploration stay in-process sonnet sub-agents ([Sub-agent models](agent-workflow.md#sub-agent-models)).

**Launch.** The coordinator opens the pane as "Open a pane" says, then starts Claude with `<checkout>` the work branch's checkout: the repo, or the ticket's worktree. It picks `<effort>` from the model table in [agent-workflow.md](agent-workflow.md#sub-agent-models).

```text
claude -n '<name>' --model opus --effort <medium|high> --permission-mode auto
```

Auto mode approves routine actions without a prompt, so the implementer's `it2`, `git` and `codex` commands run without the user pressing a key in the pane. Its classifier still blocks risky actions.

**Brief.** Send the brief a sub-agent gets ([Sub-agent briefs](agent-workflow.md#sub-agent-briefs)) with `SendMessage`, plus the coordinator's session name to reply to and the main pane's id. The implementer runs its own Codex review loop in a review pane below itself ("Review pane"), and reports back with `SendMessage` to that name.

**Close.** When the report arrives, the coordinator checks it against the brief and checks that Codex approved. Then it closes the pane and drops its id:

```bash
it2 session close --force --session <pane-id>   # without --force it prompts y/N and aborts
pane_list user.paneImplementer drop <pane-id>
```

A pane that stopped on a problem (review cap reached, failed check, needs the user) stays open, and the report names it.

**Without iTerm2.** With no `ITERM_SESSION_ID`, the coordinator runs the implementer as an in-process sub-agent with the same model, effort and brief, and says so in one line. That implementer runs the headless review in [agent-workflow.md](agent-workflow.md#headless-review-without-iterm2).

## Review pane

The implementer runs each Codex review as the interactive Codex CLI in a review pane below its own pane. The prompt and the loop are in [agent-workflow.md](agent-workflow.md), "Codex review" and "Review loop"; this section runs them in the pane.

### Trust the repo

Codex asks whether to trust a folder before it runs there, and the bypass flag does not skip that prompt. Codex decides trust at the repository root, so one saved entry covers every worktree of the repo.

Before the first review in a repo, find the repo root and check `~/.codex/config.toml`:

```sh
dirname "$(git rev-parse --path-format=absolute --git-common-dir)"
```

When the file has no `[projects."<repo root>"]` entry, add one:

```toml
[projects."<repo root>"]
trust_level = "trusted"
```

This is a standing trust for that repo, with no entries for temporary worktree paths. When the implementer cannot write the entry, it reports to the coordinator, which asks the user.

A `-c` override of the project's `trust_level` on the command line does not stop the prompt: it failed on a worktree path, on the repo root from a worktree and on a plain repo root. Only the saved entry works.

### Prepare the review

Save the spec and ticket bodies (`gh issue view <n>`) to scratchpad files and write the prompt to `<prompt-file>`. The review effort mirrors the implementer's effort.

Write the notify script `<notify-script>` and make it executable. Codex runs it after each turn, with one JSON argument:

```bash
#!/bin/bash
msg=$(jq -r '."last-assistant-message" // empty' <<< "$1")
grep -q '^VERDICT:' <<< "$msg" || exit 0
thread=$(jq -r '."thread-id"' <<< "$1")
rollout=$(find "${CODEX_HOME:-$HOME/.codex}/sessions" -name "rollout-*-$thread.jsonl" | head -1)
[ -n "$rollout" ] && grep -m1 '"type":"session_meta"' "$rollout" | jq -e '.payload.parent_thread_id' >/dev/null && exit 0
printf '%s\n' "$msg" > <verdict-file>.tmp && mv <verdict-file>.tmp <verdict-file>
printf '%s\n' "$thread" > <thread-file>
```

The script acts only on a message with a `VERDICT:` line and ignores every other notify, such as the session title. Codex may start review sub-agents, whose final messages can carry a `VERDICT:` line too; their rollout's `session_meta` line holds a `parent_thread_id`, so the script skips them. It writes the parent's message to `<verdict-file>` through a temporary file and a move, and keeps the parent's `thread-id` in `<thread-file>`. So `<verdict-file>` only ever holds the review's verdict, and `codex resume` gets a thread it can load.

Write the launch script `<script-file>`:

```bash
cd <checkout>
codex -m gpt-6.1-sol -c model_reasoning_effort=<medium|high> -s read-only -a never -c 'notify=["<notify-script>"]' "$(cat <prompt-file>)"
echo $? > <done-file>.tmp; mv <done-file>.tmp <done-file>
```

- `<checkout>` is the implementer's own working directory.
- `-s read-only -a never` makes the sandbox enforce that Codex edits no file, and Codex never stops to ask for approval. The bypass flag is not used: it does not skip the trust prompt, and auto mode denied the launch that carried it ("Create Unsafe Agents") while read-only launches ran. The flag is the likely cause of the denial, not proven.
- The `notify` setting replaces the user's configured `notify` for that session.
- End the script without `exit`: an ended shell closes its pane.

### Run a review

1. Open the pane as "Open a pane" says, from your own pane (`${ITERM_SESSION_ID#*:}`) with `MAIN` set to the main pane's id from the brief.
2. Delete `<verdict-file>` and `<done-file>`, then start the launch script in the pane:

   ```sh
   it2 session run "bash <script-file>" --session <pane-id>
   ```

3. Wait until `<verdict-file>` exists, or until `<done-file>` exists because Codex exited, with a background command such as `until [ -e <verdict-file> ] || [ -e <done-file> ]; do sleep 10; done`. `<verdict-file>` appears only with a verdict, which starts with a `VERDICT:` line. Read the verdict from `<verdict-file>`.

If `it2 session run` is refused, close the pane, run the headless commands in [agent-workflow.md](agent-workflow.md#headless-review-without-iterm2), and say so in the report. Try no other route into the pane.

### Re-review

On `VERDICT: CHANGES REQUESTED`, apply the findings in your own context and run the repo's check. A re-review resumes the same Codex session in a fresh pane: a reused pane leaves the earlier Codex idle in it. Close the review pane as "Close the review pane" says, which also stops its Codex process, then open a new pane, delete `<verdict-file>` and `<done-file>`, and run a launch script whose command is:

```bash
codex resume <thread-id> -m gpt-6.1-sol -c model_reasoning_effort=<medium|high> -s read-only -a never -c 'notify=["<notify-script>"]' "$(cat <re-review-prompt-file>)"
```

`<thread-id>` is in `<thread-file>`. The re-review prompt is the one "Codex review" in [agent-workflow.md](agent-workflow.md) describes. The resumed Codex keeps the same thread and returns its verdict.

### Close the review pane

Close the pane as soon as the verdict is `VERDICT: APPROVED`, and before a re-review opens a new one. Close it, check that Codex stopped, and drop the pane's id:

```bash
it2 session close --force --session <pane-id>
pgrep -f <notify-script>
pane_list user.paneReview drop <pane-id>
```

`it2 session close --force` left Codex running on both closes tested. The notify path is unique per review, so `pgrep` matches only that review's Codex: kill every pid it prints.

When Codex fails or the loop stops at its cap, leave the pane open and name it in the report.

## Research pane

The coordinator opens a research pane as "Open a pane" says, and [research-pane.md](research-pane.md) gives its launch flags and brief. The coordinator closes the pane when it has no more work for it, then drops its id:

```bash
it2 session close --force --session <pane-id>
pane_list user.paneResearch drop <pane-id>
```
