"""Launch the native binary with an isolated database and inspect its startup log."""

import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--platform", default="offscreen", help="Qt platform plugin to test")
    parser.add_argument("program", type=Path)
    parser.add_argument("program_args", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    program = args.program.resolve()
    with TemporaryDirectory() as directory:
        root = Path(directory)
        runtime = root / "runtime"
        runtime.mkdir(mode=0o700)
        env = dict(os.environ, QT_QPA_PLATFORM=args.platform, QT_QUICK_BACKEND="software",
                   FANCY_SMOKE_DIRECTORY=directory, XDG_RUNTIME_DIR=str(runtime),
                   XDG_CONFIG_HOME=str(root / "config"), XDG_DATA_HOME=str(root / "data"),
                   XDG_CACHE_HOME=str(root / "cache"), XDG_STATE_HOME=str(root / "state"))
        try:
            result = subprocess.run([str(program), "--smoke-test", *args.program_args], env=env,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, encoding="utf-8", errors="replace", timeout=15)
        except subprocess.TimeoutExpired as error:
            print("Startup smoke test timed out.", file=sys.stderr)
            output = error.output or ""
            if isinstance(output, bytes):
                output = output.decode("utf-8", errors="replace")
            print(output, file=sys.stderr)
            return 1
        if (result.returncode or "Main window loaded" not in result.stdout
                or re.search(r"failed to load component|TypeError|ReferenceError|binding loop|cannot assign"
                             r"|required property.*not", result.stdout, re.IGNORECASE)):
            print(f"Startup smoke test failed (exit status {result.returncode}).", file=sys.stderr)
            print(result.stdout, file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
