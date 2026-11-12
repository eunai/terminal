"""The sync decisions: keep the checkout and iTerm2's live profiles in step.

  status(name=None)   status lines: symlinks, git hooks, then per theme (one, or every theme) the
                      live profile, the palette and the Auto-swatches triggers
  pull(name)          live <theme>.json -> iterm2/<theme>/profile.json -> palette.json,
                      auto-swatches/triggers.json and presets; refused over unpushed palette or
                      trigger edits
  push(name)          palette.json + triggers.json -> profile.json + presets -> live <theme>.json;
                      refused over a Settings edit
  wrapper(prog, args) ./sync.sh's arguments: {status|pull|push} [theme], with its usage message

A theme name must be known (the Theme module knows the themes). The last synced copy of each live
profile is kept in .git/<theme>-last-sync.json: before the first sync, the committed profile.json
stands in for it. A refusal exits 1 and changes nothing; a usage error exits 2.
"""
import json
import os
import shutil
import subprocess
import sys

from . import checkout, theme
from .build import same_json

LINKS = (  # (link under HOME, target under the checkout)
    (".bash_profile", "bash/bash_profile"),
    (".bashrc", "bash/bashrc"),
    (".config/starship.toml", "themes/phosphor/starship.toml"),
    (".claude/themes/terminal.json", "claude-code/terminal.json"),
    ("Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py", "auto-swatches/hex_sgr.py"),
)


def links():
    """[(link, target)] as full paths: the symlinks install makes and status checks."""
    home, root = checkout.home(), checkout.root()
    return [(f"{home}/{link}", f"{root}/{target}") for link, target in LINKS]


def is_link_to(link, target):
    return os.path.islink(link) and os.readlink(link) == target


def git_output(*args):
    """git's output with trailing newlines dropped, or None when git fails."""
    r = subprocess.run(["git", *args], capture_output=True, text=True)
    return r.stdout.rstrip("\n") if r.returncode == 0 else None


def hooks_path_set(root):
    """True when core.hooksPath points at the checkout's githooks folder, as install sets it
    ("githooks") or as worktree tools do (an absolute path to the same folder)."""
    value = git_output("-C", root, "config", "--path", "core.hooksPath")
    if value is None:
        return False
    if not value.startswith("/"):
        value = f"{root}/{value}"  # git reads a relative path from the work tree's top
    hooks = f"{root}/githooks"
    return os.path.isdir(value) and os.path.isdir(hooks) and os.path.realpath(value) == os.path.realpath(hooks)


def cp(src, dst):
    """Copy a file's bytes onto dst as cp does; a failure ends the command as cp's would."""
    try:
        shutil.copyfile(src, dst)
    except OSError as e:
        print(f"cp: {e.filename}: {e.strerror}", file=sys.stderr)
        sys.exit(1)


class Sync:
    """One theme's files: the live profile, the repo profile and the last synced copy."""

    def __init__(self, name):
        self.theme = theme.load(name)
        self.name = name
        root = checkout.root()
        self.live = self.theme.live()
        self.repo_rel = f"iterm2/{name}/profile.json"
        self.repo = f"{root}/{self.repo_rel}"
        self.synced = f"{root}/.git/{name}-last-sync.json"  # live profile as of the last push or pull
        self.root = root

    def palette_clean(self):
        """True when palette.json holds no edits beyond what profile.json already has."""
        try:
            extracted = self.theme.extracted_palette()
            return extracted == json.loads((self.theme.dir / "palette.json").read_text())
        except (OSError, ValueError, KeyError):
            return False

    def triggers_clean(self):
        """True when auto-swatches/triggers.json (if there is one) matches profile.json's triggers."""
        if not theme.TRIGGERS.is_file():
            return True
        try:
            extracted = self.theme.extracted_triggers()
            return extracted is not None and extracted == json.loads(theme.TRIGGERS.read_text())
        except (OSError, ValueError, KeyError):
            return False

    def live_unchanged(self):
        """True when iTerm2 has not touched the live profile since the last push or pull, so any
        difference from the repo file is an unpushed repo edit. Before the first sync, the last
        committed profile.json stands in for the last synced copy."""
        if os.path.isfile(self.synced):
            return same_json(self.live, self.synced)
        r = subprocess.run(["git", "-C", self.root, "show", f"HEAD:{self.repo_rel}"],
                           capture_output=True)
        if r.returncode != 0:
            return False
        try:
            return json.loads(self.live.read_text()) == json.loads(r.stdout)
        except (OSError, ValueError):
            return False

    def status(self):
        name, rel = self.name, self.repo_rel
        if not self.live.is_file():
            print(f"  MISSING  live {name}.json (run ./sync.sh push {name})")
        elif same_json(self.live, self.repo):
            print(f"  ok       live {name}.json matches {rel}")
        elif self.live_unchanged():
            print(f"  DIFFERS  {rel} has unpushed edits -> ./sync.sh push {name}")
        else:
            print(f"  DIFFERS  live {name}.json changed (edited in iTerm2 Settings?) -> ./sync.sh pull {name}")
        if self.palette_clean():
            print(f"  ok       palette.json matches {rel}")
        else:
            print(f"  DIFFERS  palette.json has unpushed edits -> ./sync.sh push {name}")
        if self.triggers_clean():
            print(f"  ok       auto-swatches/triggers.json matches {rel}")
        else:
            print(f"  DIFFERS  auto-swatches/triggers.json has unpushed edits -> ./sync.sh push {name}")

    def pull(self):
        name = self.name
        if not self.palette_clean():
            print(f"themes/{name}/palette.json has unpushed edits and pull would replace them.", file=sys.stderr)
            print(f"Save them elsewhere, run git checkout themes/{name}/palette.json, pull, re-apply them, push.",
                  file=sys.stderr)
            sys.exit(1)
        if not self.triggers_clean():
            print(f"auto-swatches/triggers.json has edits not pushed to {name} and pull would replace them.",
                  file=sys.stderr)
            print(f"Run ./sync.sh push {name} first, or git checkout auto-swatches/triggers.json.", file=sys.stderr)
            sys.exit(1)
        cp(self.live, self.repo)
        self.theme.extract()
        self.theme.extract_triggers()
        self.theme.build()  # refresh presets and normalise formatting
        cp(self.repo, self.live)
        cp(self.repo, self.synced)
        print(f"pulled live {name}.json into {self.root}")

    def push(self):
        name = self.name
        if self.live.is_file() and not same_json(self.live, self.repo) and not self.live_unchanged():
            print(f"live {name}.json has changes that are not in {self.repo_rel}.", file=sys.stderr)
            print(f"Save your palette.json edits elsewhere, run git checkout themes/{name}/palette.json, "
                  f"pull {name}, re-apply them, push {name}.", file=sys.stderr)
            sys.exit(1)
        self.theme.build()
        self.live.parent.mkdir(parents=True, exist_ok=True)
        cp(self.repo, self.live)
        cp(self.repo, self.synced)
        print(f"pushed to {self.live} (iTerm2 reloads it automatically)")


def status(name=None):
    root = checkout.root()
    print("symlinks:")
    for link, target in links():
        if is_link_to(link, target):
            print(f"  ok       {link} -> {target}")
        else:
            print(f"  BROKEN   {link} (expected symlink to {target}; run ./install.sh)")
    print("git hooks:")
    if hooks_path_set(root):
        print(f"  ok       core.hooksPath -> {git_output('-C', root, 'config', 'core.hooksPath')}")
    else:
        print("  MISSING  core.hooksPath is not githooks (run ./install.sh)")
    for t in [name] if name else theme.names():
        print(f"{t.upper()}:")
        Sync(t).status()


def pull(name):
    Sync(name).pull()


def push(name):
    Sync(name).push()


def wrapper(prog, args):
    """./sync.sh {status|pull|push} [theme]: no command means status; pull and push with no theme
    act on the tool default theme. A wrong call prints ./sync.sh's usage and exits 2."""
    names = theme.names()

    def usage():
        print(f"usage: {prog} {{status|pull|push}} [theme]", file=sys.stderr)
        print(f"themes: {' '.join(names)}", file=sys.stderr)
        sys.exit(2)

    def known(name):
        if name not in names:
            print(f"unknown theme: {name}", file=sys.stderr)
            usage()
        return name

    if len(args) > 2:
        usage()
    cmd = args[0] if args and args[0] else "status"
    if cmd == "status":
        # An empty theme reports every theme, as ./sync.sh did ("${1:-$(themes)}").
        status(known(args[1]) if len(args) == 2 and args[1] else None)
    elif cmd in ("pull", "push"):
        name = known(args[1] if len(args) == 2 and args[1] else theme.DEFAULT)
        if cmd == "pull":
            pull(name)
        else:
            push(name)
    else:
        usage()
