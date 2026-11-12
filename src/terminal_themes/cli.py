"""The command line of terminal-themes, which uv runs from the checkout (uv run terminal-themes ...).

Every subcommand takes the arguments, prints the lines and exits with the statuses that the
commands it replaces had: ./sync.sh, ./install.sh, tools/contrast.py and iterm2/build.py.

Those four files start the tool. The two Python files and ./sync.sh call it as
`terminal-themes --wrapper {sync PROG|contrast|build} ARGS...`, which reads ARGS exactly as the old
command did, usage message and exit status included; this form is not in the help.
"""
import argparse
import signal
import sys

from . import build, contrast, install, sync, theme

DESCRIPTION = """Screen terminal themes for iTerm2: keep the checkout and iTerm2's live profiles in step,
set up a Mac, check contrast and build profiles. THEME is a folder in themes/ (%s); where a
subcommand takes an optional THEME, pull, push, contrast and build use %s without one, and
status reports every theme. ./sync.sh, ./install.sh, tools/contrast.py and iterm2/build.py start
the same subcommands."""


def _known(name):
    """The theme name, or the Theme module's unknown-theme message and exit status 1."""
    theme.load(name)
    return name


def _status(a):
    sync.status(_known(a.theme) if a.theme is not None else None)


def _pull(a):
    sync.pull(_known(a.theme))


def _push(a):
    sync.push(_known(a.theme))


def _install(a):
    install.run_steps()


def _contrast(a):
    return contrast.run(a.theme, a.profile)


def _build(a):
    return build.run([a.operation, *a.args])


def parser():
    names = theme.names()
    p = argparse.ArgumentParser(
        prog="terminal-themes", description=DESCRIPTION % (", ".join(names), theme.DEFAULT),
        formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(title="subcommands", metavar="SUBCOMMAND", required=True)

    def add(name, run, summary, description=None):
        s = sub.add_parser(name, help=summary, description=description or summary,
                           formatter_class=argparse.RawDescriptionHelpFormatter)
        s.set_defaults(run=run)
        return s

    s = add("status", _status, "show what differs: symlinks, git hooks, and per theme the live profile, "
            "palette.json and auto-swatches/triggers.json (./sync.sh status)")
    s.add_argument("theme", nargs="?", metavar="THEME", help="report only this theme (default: every theme)")
    s = add("pull", _pull, "bring a Settings edit in: live profile -> iterm2/<theme>/profile.json -> "
            "palette.json, auto-swatches/triggers.json and presets (./sync.sh pull)")
    s.add_argument("theme", nargs="?", default=theme.DEFAULT, metavar="THEME", help=f"default: {theme.DEFAULT}")
    s = add("push", _push, "send palette edits out: palette.json and auto-swatches/triggers.json -> "
            "iterm2/<theme>/profile.json and presets -> live profile (./sync.sh push)")
    s.add_argument("theme", nargs="?", default=theme.DEFAULT, metavar="THEME", help=f"default: {theme.DEFAULT}")
    add("install", _install, "set up this Mac: Homebrew packages and fonts, symlinks, git hooks, Bash 5 as "
        "login shell, the launchd PATH, the live profiles and iTerm2 settings (./install.sh)",
        install.__doc__)
    s = add("contrast", _contrast, "print WCAG contrast grades for a theme; exits 1 if any is LOW "
            "(tools/contrast.py)", contrast.__doc__)
    s.add_argument("theme", nargs="?", metavar="THEME", help=f"default: {theme.DEFAULT}")
    s.add_argument("profile", nargs="?", metavar="PROFILE",
                   help="profile JSON to grade (default: the live profile, or iterm2/<theme>/profile.json)")
    s = add("build", _build, "convert colors between palette.json and profile.json, write the shared "
            "triggers, print the live path (iterm2/build.py)", build.__doc__)
    s.add_argument("operation", choices=build.OPERATIONS, metavar="OPERATION",
                   help="one of: " + ", ".join(build.OPERATIONS))
    s.add_argument("args", nargs="*", metavar="ARG", help="the operation's arguments, as listed above")
    return p


def wrapper(args):
    """The calls of ./sync.sh, tools/contrast.py and iterm2/build.py, with their old argument rules."""
    kind, rest = (args[0], args[1:]) if args else ("", [])
    if kind == "sync" and rest:
        sync.wrapper(rest[0], rest[1:])
        return 0
    if kind == "contrast":
        return contrast.run(rest[0] if rest else None, rest[1] if len(rest) > 1 else None)
    if kind == "build":
        return build.run(rest)
    sys.exit(f"terminal-themes: unknown wrapper call: {' '.join(args)}")


def main(argv=None):
    # Die quietly on a closed pipe (./sync.sh status | head), as the Bash scripts did.
    signal.signal(signal.SIGPIPE, signal.SIG_DFL)
    sys.stdout.reconfigure(line_buffering=True)  # keep printed lines in order with the commands' own output
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["--wrapper"]:
        return wrapper(argv[1:])
    a = parser().parse_args(argv)
    return a.run(a) or 0
