# Git workflow

Read this guide before creating a branch or commit, or using `gh` to create or comment on pull requests, issues, or releases.

## Commit messages

Write every commit message as a Conventional Commit:

```text
<type>[(<scope>)][!]: <description>

[body]

[footers]
```

- **Type**: `feat` for a new feature, `fix` for a bug fix. Other changes take another type, such as `build`, `chore`, `ci`, `docs`, `perf`, `refactor`, `style` or `test`.
- **Scope**: optional, a noun in parentheses naming the part of the codebase, as in `fix(parser):`.
- **Description**: a short summary of the change, right after the colon and space.
- **Body**: optional free-form paragraphs, starting one blank line after the description.
- **Footers**: optional, starting one blank line after the body. Each is a token, then `: ` or ` #`, then a value, as in `Refs: #12`. A token joins its words with `-`, as in `Reviewed-by`.
- **Breaking change**: mark it with `!` directly before the colon, a `BREAKING CHANGE: <what breaks>` footer, or both. Write the footer token in uppercase; `BREAKING-CHANGE` means the same.

## Branch names

Name every branch `<type>/<description>`. The trunk branches `main`, `master` and `develop` take no prefix.

- **Type**, by the purpose of the work: `feature/` or `feat/` for a new feature, `bugfix/` or `fix/` for a bug fix, `hotfix/` for an urgent fix, `release/` to prepare a release (`release/v1.2.0`), and `chore/` for non-code work such as dependency or documentation updates.
- **Description**: lowercase letters and digits, words joined by single hyphens. A dot may sit between two letters or digits, usually in a version: `chore/upgrade-node-v20.11`.
- The description starts and ends with a letter or digit, and hyphens and dots never repeat or touch: `feature/new--login` and `release/v1.-2.0` are invalid.
- Keep it short and name the work. Include the ticket number when there is one: `feature/issue-123-new-login`.

## When a work branch is required

Non-trivial work happens on a work branch. Work is non-trivial when it changes any of:

- application behaviour;
- production configuration;
- build, release, or CI pipeline behaviour;
- dependencies; or
- tests.

Documentation-only work goes straight to the trunk branch. Documentation that belongs to non-trivial work goes on that work branch with the related change. After the branch's pull request is merged, follow-up documentation for that work goes straight to the trunk branch.

## Safety

Change Git configuration, force-push, or skip a commit hook (`--no-verify`) only on the user's explicit instruction. When a hook rejects a commit, fix the cause and commit again.

## Pull requests and changelog

Open a pull request from the work branch after the repo's checks pass. Keep the title in Conventional Commits form, because a squash merge uses it as the commit title.

Update `Unreleased` in `CHANGELOG.md` for changes a user can see, as the repo's versioning rules say. Documentation-only changes get no entry.

## Merging a pull request

This section says how to merge, never whether. Merge a pull request, or push to the trunk branch, only when the owner asked for that merge; otherwise ask first.

Choose the method for each pull request: squash merge by default, a merge commit when the table says so. Rebase-merge stays off: GitHub rewrites every SHA and the committer, drops signature verification, adds no PR number, and puts each review-fix commit on the trunk branch.

| Choose       | When                                                                                                                                                                  |
| ------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Squash merge | The default. The branch is one unit of work whose commits add no history value: work in progress, fixups, review fixes, one small change.                             |
| Merge commit | Each commit is meaningful and already Conventional, such as a branch carrying several tickets that each have `Refs: #N`. Squashing would lose the per-ticket history. |

- Write a squash commit message as a valid Conventional Commit: keep the useful body, keep the `Refs:` and `Closes` footers.
- Merging into an integration branch that later merges to the trunk branch is the usual merge-commit case.
- State the method and the reason in one line, in the pull request or the report: `Merge method: squash, one unit of work with review fixups.`
- A ticket branch going into its integration branch is not a pull request merge. Merge the integration tip into the ticket branch, then fast-forward the integration branch to it. History stays linear.
