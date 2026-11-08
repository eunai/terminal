# Agent workflow

Read this guide when you start a session, delegate work to a sub-agent, or close a piece of work.

## Coordinator

The main agent that owns the session is the coordinator. It delegates work to sub-agents and implementer panes, and edits no repository file itself, except a trivial edit: a typo, a broken link, or a stale number in a single document, with no code, behaviour, or agent-instruction wording involved. Anything touching code, tests, configuration, `AGENTS.md`, `CLAUDE.md`, or `docs/agents/` goes to a sub-agent. The coordinator may run read-only commands (`git status`, `gh` reads, test runs) and write memory.

## Work sizes

Every piece of work that begins with `/grill-with-docs` gets a work size at the end of the grill. The coordinator proposes the size with a one-line reason, and the user confirms.

| Size     | Fits                                                                                                                    | Path                                          |
| -------- | ----------------------------------------------------------------------------------------------------------------------- | --------------------------------------------- |
| small    | One concern, no new behaviour contract, no glossary or ADR change, and one sub-agent can finish it in a single context. | Implement right away.                         |
| specced  | A real contract or several modules, but one sequential piece.                                                           | `/to-spec`, then `/implement`.                |
| ticketed | Independent slices with blocking edges.                                                                                 | `/to-spec`, `/to-tickets`, `/implement-spec`. |

## Hand-offs

`/to-spec`, `/to-tickets`, `/implement`, and `/implement-spec` set `disable-model-invocation: true`, so only the user can invoke them. At each hand-off the coordinator asks the user to type the command and waits. After the user invokes one, the coordinator follows the loaded instructions by delegating to sub-agents.

## Sub-agent models

Set `model` and `effort` explicitly on every sub-agent and on every implementer pane's launch command, so none inherits the default.

Implementers (agents that change code, configuration, tooling or tests) run as Claude sessions in **implementer panes**, as `docs/agents/iterm2.md` says, when that file exists and `ITERM_SESSION_ID` is set. Otherwise an implementer is an in-process sub-agent with the same model, effort and brief, and the coordinator says so in one line. Doc edits, git chores and exploration stay in-process sonnet sub-agents.

| Work                                                                                      | Model and effort                                 |
| ----------------------------------------------------------------------------------------- | ------------------------------------------------ |
| Documents (`AGENTS.md`, `docs/**`)                                                        | `sonnet-5.5-high`                                |
| Git steps (branching, merging, cleanup) and chores (exploration, issue and board updates) | `sonnet-5.5-high`                                |
| Code changes (implementer)                                                                | `opus-5.5-medium`; `opus-5.5-high` when complex  |
| Code review                                                                               | Codex `gpt-6.1-sol-medium`; `-high` when complex |
| Review fixes                                                                              | The implementer itself, in the same context      |

The implementer runs its own Codex review. Review effort mirrors the implementer's effort. Work is complex when any of these holds:

- it touches authentication, secrets or tokens, or a transport to an external device or service;
- it changes a contract an ADR covers;
- it spans three or more modules; or
- the user or the spec flags the ticket as hard.

Everything else is medium. The coordinator picks medium or high alone and states the choice in one line.

## Sub-agent briefs

Each brief:

- names the goal, the model, and the effort;
- points to context instead of copying it: `AGENTS.md`, the spec or ticket, the diff command, and an earlier ticket's hand-off as a pointer to the commit that carries it;
- states that the ticket's acceptance criteria win over the hand-off, and that a conflict goes back to the coordinator before work starts;
- asks for a short report; and
- keeps commits, pushes, and merges with the user, unless the brief says the user asked for them.

An implementer pane gets the same brief, plus the coordinator's session name and the main pane's id, sent as "Implementer pane" in `docs/agents/iterm2.md` says. It reports back with `SendMessage`.

A sub-agent or implementer that needs the user reports to the coordinator, which asks.

## Codex review

Codex reviews each finished piece of work. The implementer commits, runs `pnpm check` or the repo's check, and runs the review itself. Where it runs depends on iTerm2:

- **With iTerm2** (`docs/agents/iterm2.md` exists and `ITERM_SESSION_ID` is set): in a review pane below the implementer's own pane, as that file says, so the user watches Codex live in the real interactive CLI.
- **Without iTerm2**: with the headless commands below.

Both ways use the prompt below and end on the `VERDICT:` line.

### The prompt

The first prompt:

- opens with Codex's role: it is the reviewer; the main agent is the coordinator, which delegated the work; the Claude implementer that wrote the change applies the fixes; and Codex edits no file;
- points to the diff command (`git diff <fixed-point>...HEAD`), the saved spec and ticket files, `AGENTS.md`, the repo's coding standards, and [GLOSSARY.md](../../GLOSSARY.md);
- tells Codex to follow `~/.agents/skills/code-review/SKILL.md` and cover both of its axes, Standards and Spec, in one run;
- tells Codex to leave `.env` files unread; and
- tells Codex to end its final message with one line: `VERDICT: APPROVED` when no blocking finding remains, otherwise `VERDICT: CHANGES REQUESTED`.

A blocking finding is a correctness bug, a missed spec requirement, or a standards breach. A re-review prompt lists the fixes applied, asks Codex to check them and the diff again, and repeats the verdict-line instruction.

The implementer saves the spec and ticket bodies (`gh issue view <n>`) to scratchpad files first, and the prompt points to those files.

### Headless review (without iTerm2)

Codex's read-only sandbox has no network, so the saved files are what Codex reads. The implementer writes the prompt to a scratchpad file and runs the first review:

```text
codex exec -m gpt-6.1-sol -c model_reasoning_effort=<medium|high> -s read-only -o <verdict-file> - < <prompt-file> > <out-file> 2>&1
```

Each later review resumes the same Codex session, so Codex checks the fixes against its own earlier findings. The session id is on the `session id:` line near the top of the first `<out-file>`:

```text
codex exec resume <session-id> -m gpt-6.1-sol -c model_reasoning_effort=<medium|high> -c sandbox_mode=read-only -o <verdict-file> - < <prompt-file> > <out-file> 2>&1
```

`-o` writes only Codex's final message, the **verdict**, to `<verdict-file>`; `<out-file>` keeps the full trace for debugging. The implementer reads its findings from `<verdict-file>`. Set the Bash timeout to the 600000 ms maximum, or run the same command in the background. `-m` is required. Both commands read the prompt from stdin (`-`).

If Codex fails (a non-zero exit, an empty `<verdict-file>`, or an auth error), the implementer reads `<out-file>` for the cause, then stops and reports. No other reviewer is substituted.

### Pane review (with iTerm2)

"Review pane" in `docs/agents/iterm2.md` holds the pane, the launch script, the notify script and the wait. If Codex fails or never writes a `VERDICT:` line, the implementer stops and reports. No other reviewer is substituted.

## Review loop

1. Codex reviews.
2. On `VERDICT: CHANGES REQUESTED`, the implementer applies the findings in its own context, and Codex reviews again in the same session.
3. On `VERDICT: APPROVED`, the loop ends. With iTerm2 the implementer closes its review pane. It merges the integration tip when the skill that delegated the work asks for that, and reports to the coordinator.
4. The coordinator checks the report against the brief and the approval. With an implementer pane it then closes that pane, as "Implementer pane" in `docs/agents/iterm2.md` says.

Codex reviews at most 3 times. If the third verdict is still `CHANGES REQUESTED`, the loop stops, the implementer reports, and the coordinator tells the user. A pane that stopped on a problem stays open. Non-blocking findings go in the report.

Document-only changes skip the Codex loop; the doc sub-agent runs `/writing-for-agents` instead.

## Concurrency

At most 2 Opus implementers run at once, in implementer panes or in-process; reviews and sonnet chores do not count. The coordinator resumes an agent that stopped on a rate limit with a message after the reset time.

## Branches and git

Branching follows the [git workflow](git-workflow.md):

- Code changes: a `sonnet-5.5-high` git sub-agent creates the work branch before the opus implementer starts, and an implementer pane launches with that branch's checkout as its working directory (`docs/agents/iterm2.md`, "Implementer pane").
- Docs-only work goes straight to the trunk branch.
- Ticketed work uses `/implement-spec`'s integration branch and per-ticket worktrees.

Commits, pushes, and merges stay user-gated as in the [git workflow](git-workflow.md). Invoking `/implement` or `/implement-spec` counts as asking for a commit. For a small change the coordinator asks before committing.

## Missing skill

When an agent cannot find a skill:

1. List `~/.claude/skills/` with `ls`. Entries are symlinks into `~/.agents/skills`, so Glob misses them.
2. If the skill is user-invoked or still not found, ask the user to invoke it and wait. Use only the skill the user named.

A sub-agent that hits this reports to the coordinator, which asks the user.

## Progress board

The progress board runs only when the user invokes it.

## SemVer step

At the end of every piece of work, in all three sizes, the coordinator states in one line of the closing report the SemVer impact (the bump level from the versioning rules, or "none, docs only") and whether it warrants a new version tag and release. A release is cut only when the user asks.

## Editing agent documents

A sub-agent that edits `AGENTS.md`, `CLAUDE.md`, a skill, or a file in `docs/agents/` calls the Skill tool with `writing-for-agents` first.
