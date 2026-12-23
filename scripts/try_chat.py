#!/usr/bin/env python3
"""Runs the real thing in a pretend terminal: downloads a small model (253 MB) from a clean start, asks it one question and closes.

  python3 scripts/try_chat.py [model]
"""
import os
import pathlib
import pty
import re
import select
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
HIDDEN = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")   # colors and other codes that a terminal does not show
MODEL = sys.argv[1] if len(sys.argv) > 1 else "gemma3-270m"


def main():
    home = tempfile.mkdtemp(prefix="library-test-")
    text = subprocess.run([sys.executable, str(ROOT / "scripts/library.py"), "script", MODEL], check=True, capture_output=True, text=True).stdout
    file = pathlib.Path(home, "run.sh")
    file.write_text(text, encoding="utf-8")
    pid, fd = pty.fork()
    if pid == 0:
        os.environ.update(MINDYARD_HOME=home + "/yard", TERM="xterm", NO_COLOR="1")
        os.execvp("bash", ["bash", "-c", f"cat '{file}' | bash"])   # the same way as curl ... | bash
    raw = seen = ""

    def wait_for(words, seconds, start=0):
        nonlocal raw, seen
        end = time.time() + seconds
        while words not in seen[start:]:
            if time.time() > end:
                raise SystemExit(f"FAIL: waited {seconds} seconds for {words!r}")
            if select.select([fd], [], [], 1)[0]:
                try:
                    new = os.read(fd, 4096).decode("utf-8", "replace")
                except OSError:
                    raise SystemExit(f"FAIL: it closed before {words!r}")
                raw += new
                seen = HIDDEN.sub("", raw)
                sys.stdout.write(new)
                sys.stdout.flush()

    try:
        wait_for("Ready.", 900)
        wait_for("> ", 10, seen.index("Ready."))
        at = len(seen)
        os.write(fd, b"What is the capital of France? Answer in one sentence.\n")
        wait_for("Paris", 120, at)
        wait_for("\n> ", 60, seen.index("Paris", at))
        os.write(fd, b"/bye\n")
        wait_for("Saved in", 10, at)
        if os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]) != 0:
            raise SystemExit("FAIL: it closed with an error")
        print("\nPASS")
    finally:
        try:
            os.kill(pid, 15)
        except ProcessLookupError:
            pass
        shutil.rmtree(home, ignore_errors=True)


if __name__ == "__main__":
    main()
