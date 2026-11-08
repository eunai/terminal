# Research pane

Read this guide before you start research in a research pane.

A **research pane** is a second Claude session in an iTerm2 pane, in the row below the main pane. It reads its sources and writes its own report. Its brief limits writes to `docs/research/`, and an allow rule pre-approves edits there. Use it when research spans many files or repos and the findings belong in the repo: an in-process read-only sub-agent cannot write files, and its tool output fills the main context.

Reports live in `docs/research/YYYYMMDD_HHMM-<blurb>/README.md`, and every claim cites a primary source (file and line, commit sha, or official URL).

[iterm2.md](iterm2.md) covers splitting, the profile, naming, the pane list, the trust dialog and closing.

## Launch

Open the pane and start Claude as [iterm2.md](iterm2.md#open-a-pane) says, with `<checkout>` the repo:

```bash
claude -n '<name>' --model opus --effort high --permission-mode auto --allowedTools 'Edit(docs/research/**)'
```

Auto mode keeps the pane from stopping on a permission prompt for a read-only command; a pane launched in a prompting mode sat idle on one until the user noticed. Auto mode may approve an action without a prompt, so writing only within `docs/research/` is the pane's rule from its brief, and the allow rule pre-approves edits there.

The launch has no `--disallowedTools`. An `Edit(...)` rule covers Write and NotebookEdit too, and a deny rule overrides any allow rule, so `--disallowedTools Edit` would block the report as well.

## Brief and collect

1. Send the brief with `SendMessage`. It holds:
   - the question and the sources to use;
   - the target path `docs/research/YYYYMMDD_HHMM-<blurb>/README.md`;
   - the rule to write only within `docs/research/`;
   - the instruction to do the reading and writing itself and start no sub-agents, including through the `research` skill, which otherwise hands the work to a background agent;
   - the coordinator's session name to reply to; and
   - a checkable done criterion: every question answered or marked not found, and every claim cited.
2. The pane writes the report to the target path and replies with a short summary, which arrives as a cross-session message.
3. The coordinator reviews the report and commits it, then closes the pane as [iterm2.md](iterm2.md#research-pane) says.
