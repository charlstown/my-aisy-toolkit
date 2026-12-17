"""Verify the writer terminal from one local Herdr snapshot."""

import json
import os
from pathlib import Path
import subprocess


def run(cwd, executable, *arguments, env=None):
    return subprocess.check_output(
        [executable, *arguments], cwd=cwd, encoding="utf-8", env=env,
        stdin=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5,
    ).strip()


def git_common_dir(cwd):
    env = os.environ.copy()
    for name in ("GIT_DIR", "GIT_WORK_TREE", "GIT_COMMON_DIR", "GIT_INDEX_FILE"):
        env.pop(name, None)
    env.update(GIT_OPTIONAL_LOCKS="0", GIT_TERMINAL_PROMPT="0")
    path = Path(run(cwd, "git", "rev-parse", "--path-format=absolute", "--git-common-dir", env=env))
    if not path.is_absolute():
        return None
    return path.resolve(strict=True)


def verify_writer(plan_worktree):
    pane_id = os.environ.get("HERDR_PANE_ID", "")
    if not pane_id.strip():
        return None

    common_dir = git_common_dir(plan_worktree)
    if common_dir is None:
        return None
    herdr = os.environ.get("HERDR_BIN_PATH") or "herdr"
    snapshot = json.loads(run(plan_worktree, herdr, "api", "snapshot"))
    panes = snapshot["result"]["snapshot"]["panes"]
    if not isinstance(panes, list) or any(not isinstance(pane, dict) for pane in panes):
        return None

    matches = [pane for pane in panes if pane.get("pane_id") == pane_id]
    if len(matches) != 1:
        return None
    pane = matches[0]
    terminal_id = pane.get("terminal_id")
    if not isinstance(terminal_id, str) or not terminal_id.strip():
        return None
    if not pane.get("agent") or pane.get("agent_status") != "working":
        return None

    cwd = Path(pane.get("cwd") or pane.get("foreground_cwd") or "")
    if not cwd.is_absolute() or git_common_dir(cwd) != common_dir:
        return None
    return {"pane_id": pane_id, "terminal_id": terminal_id}


def main():
    try:
        writer = verify_writer(Path.cwd())
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError, RuntimeError):
        return 1
    if writer is None:
        return 1
    print(json.dumps(writer, separators=(",", ":")))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
