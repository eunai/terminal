# Useful terminal apps

Terminal apps that work well in this setup (iTerm2, Bash 5, the SPRITE profile). Use this list to pick an app for a job or to suggest one to the person. Each entry says what the app is for, when to reach for it, how to install and start it, and how it fits with SPRITE.

To check whether an app is installed, run `command -v <app>`. For its keys and options, run its own help. This file records only what those lookups cannot tell you.

## lazygit

A full-screen app that shows a Git repository in panels: files, branches, commits, stash, and the diff of whatever is selected. You run Git operations with single keys instead of typing commands. Under the hood it runs ordinary `git` commands, so the history it writes is the same.

**Reach for it** when you want to see branches and commit history together, stage parts of a file, or rebase, cherry-pick, or check out a branch without looking up the command. For a one-off glance at history, `git log --graph --oneline --decorate --all` is enough.

- **Install:** `brew install lazygit`
- **Start:** run `lazygit` inside a repository. Press `?` for the keys in the current panel and `q` to quit.
- **Fit with SPRITE:** lazygit draws with the terminal's ANSI colors, so it follows the swap between the Light palette and the Dimmed palette. It is a full-screen app, so Auto-swatches do not mark hex codes inside it.
