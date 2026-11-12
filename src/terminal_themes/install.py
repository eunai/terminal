"""The install steps: set up the themes and the shell environment on a Mac with iTerm2.

./install.sh checks the platform and Homebrew, installs uv if it is missing, then starts run().
Safe to re-run: each step checks first. Steps that need sudo are printed before they run. A command
that fails ends the install with its exit status, as `set -e` did in the Bash script before.
"""
import os
import shutil
import subprocess
import sys

from . import checkout, sync, theme

BASH5 = "/opt/homebrew/bin/bash"
# Each theme's iTerm2 profile GUID, recorded here when the theme is added (iterm2/<theme>/profile.json).
SPRITE_GUID = "5B21D0C0-0221-4A11-9E00-07AC0D000221"    # iterm2/sprite/profile.json; picked per window
NODE_GUID = "986EFFD6-46A2-4E2A-A4B8-7548F4127980"      # iterm2/node/profile.json; picked per window
PHOSPHOR_GUID = "66417556-39F6-45DE-AB0B-B4DB2A94DB55"  # iterm2/phosphor/profile.json; the default profile
SURAMAR_GUID = "CF03E61F-AD82-49EF-B2C5-F8581BEBD05F"   # iterm2/suramar/profile.json; picked per window
LAUNCHD_PATH = "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
FORMULAE = ("bash", "starship", "bash-completion@2")
CASKS = ("font-share-tech-mono", "font-jetbrains-mono-nerd-font")
SHELL_INTEGRATION = "https://iterm2.com/shell_integration/bash"
ITERM2 = "com.googlecode.iterm2"


def step(title):
    print(f"\n==> {title}")


def _not_found(cmd):
    print(f"{cmd[0]}: command not found", file=sys.stderr)


def run(*cmd, input=None, stdout=None):
    """Run a command; if it fails, end the install with its exit status."""
    try:
        r = subprocess.run(cmd, input=input, stdout=stdout)
    except FileNotFoundError:
        _not_found(cmd)
        sys.exit(127)
    if r.returncode != 0:
        sys.exit(r.returncode)


def succeeds(*cmd):
    """True when a check command exits 0; its output is dropped."""
    try:
        return subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0
    except FileNotFoundError:
        return False


def output(*cmd, stderr=None):
    """A check command's output with trailing newlines dropped; a failure gives what it printed."""
    try:
        r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=stderr, text=True)
    except FileNotFoundError:
        if stderr is None:
            _not_found(cmd)
        return ""
    return r.stdout.rstrip("\n")


def second_fields(text):
    """The second field of each line, one per line, as `awk '{print $2}'` prints them."""
    return "\n".join((line.split() + ["", ""])[1] for line in text.splitlines()).rstrip("\n")


def sudo_run(*cmd):
    print(f"    sudo: {' '.join(cmd)}")
    run("sudo", *cmd)


def link(target, link):
    """Point link at target; an old link into the checkout is repaired, anything else is moved
    to <link>.pre-terminal first."""
    if sync.is_link_to(link, target):
        print(f"    ok {link}")
        return
    if os.path.islink(link) and os.readlink(link).startswith(checkout.root() + "/"):
        os.unlink(link)  # an old link into this folder (moved file): repair it, no backup needed
    elif os.path.lexists(link):
        shutil.move(link, f"{link}.pre-terminal")  # as mv: a fixed backup name
        print(f"    moved old {link} to {link}.pre-terminal")
    os.makedirs(os.path.dirname(link), exist_ok=True)
    os.symlink(target, link)
    print(f"    linked {link} -> {target}")


def run_steps():
    root, home = checkout.root(), checkout.home()

    step("Homebrew packages")
    for f in FORMULAE:
        if not succeeds("brew", "list", "--formula", f):
            run("brew", "install", f)
    for c in CASKS:
        if not succeeds("brew", "list", "--cask", c):
            run("brew", "install", "--cask", c)

    step("Symlinks")
    # PHOSPHOR's prompt (the default profile) is the fallback; bash/bashrc picks each theme's config.
    # The Claude Code theme is selected once with /theme.
    for path, target in sync.links():
        link(target, path)

    step("Git hooks (commit message and shebang checks)")
    if sync.hooks_path_set(root):
        print(f"    ok core.hooksPath is {sync.git_output('-C', root, 'config', 'core.hooksPath')}")
    else:
        run("git", "-C", root, "config", "core.hooksPath", "githooks")
        print("    set core.hooksPath to githooks")

    step("iTerm2 shell integration for bash")
    integration = f"{home}/.iterm2_shell_integration.bash"
    if os.path.isfile(integration):
        print("    ok")
    else:
        run("curl", "-fsSL", SHELL_INTEGRATION, "-o", integration)

    step("Login shell: Bash 5")
    try:
        with open("/etc/shells", encoding="utf-8", errors="surrogateescape") as f:
            listed = BASH5 in f.read().splitlines()
    except OSError:
        listed = False
    if listed:
        print("    ok /etc/shells")
    else:
        # Carried over from the Bash script: its `sudo:` line went to /dev/null with tee's output,
        # so this sudo step is not printed before it runs.
        run("sudo", "tee", "-a", "/etc/shells", input=f"{BASH5}\n".encode(), stdout=subprocess.DEVNULL)
    if second_fields(output("dscl", ".", "-read", home, "UserShell")) == BASH5:
        print("    ok login shell")
    else:
        run("chsh", "-s", BASH5)

    step("launchd PATH for GUI apps (takes effect after reboot)")
    if output("launchctl", "getenv", "PATH", stderr=subprocess.DEVNULL) == LAUNCHD_PATH:
        print("    ok")
    else:
        sudo_run("launchctl", "config", "user", "path", LAUNCHD_PATH)

    step("iTerm2 profiles and global settings")
    for d in sorted(p.name for p in theme.THEMES.iterdir() if p.is_dir() and not p.name.startswith(".")):
        sync.wrapper(f"{root}/sync.sh", ["push", d])
    run("defaults", "write", ITERM2, "Default Bookmark Guid", "-string", PHOSPHOR_GUID)  # new windows open in PHOSPHOR
    run("defaults", "write", ITERM2, "TabStyleWithAutomaticOption", "-int", "4")  # chrome follows macOS appearance
    run("defaults", "write", ITERM2, "TerminalMargin", "-int", "14")
    run("defaults", "write", ITERM2, "TerminalVMargin", "-int", "10")
    print("    done; quit and reopen iTerm2 to apply theme and margins")

    step("Auto-swatches need iTerm2's Python runtime")
    if os.access(f"{home}/Library/Application Support/iTerm2/uv/bin/uv", os.X_OK):
        print("    ok")
    else:
        print("    install it in iTerm2: Scripts > Manage > Install Python Runtime, then restart iTerm2")
        print("    until then, set the eight Auto-swatches triggers to \"disabled\": true in "
              "auto-swatches/triggers.json and push each theme")

    step("Done. Check with: ./sync.sh status, then python3 tools/contrast.py THEME for each theme")
