"""Fetch and verify the SQLite amalgamation used by the Windows compiler."""

import hashlib
from io import BytesIO
from pathlib import Path
import sys
from urllib.request import urlopen
from zipfile import ZipFile


def main():
    archive = "sqlite-amalgamation-3550000"
    expected = "d1ae05ff834bde94ce8d795034d3727ea12fae09711b96703539ba580b824214"
    with urlopen(f"https://sqlite.org/2026/{archive}.zip", timeout=60) as response:
        payload = response.read()
    if hashlib.sha3_256(payload).hexdigest() != expected:
        raise SystemExit("SQLite archive did not match its published SHA3-256 digest")
    destination = Path(sys.argv[1])
    destination.mkdir(parents=True, exist_ok=True)
    with ZipFile(BytesIO(payload)) as source:
        for name in ("sqlite3.c", "sqlite3.h"):
            (destination / name).write_bytes(source.read(f"{archive}/{name}"))


if __name__ == "__main__":
    main()
