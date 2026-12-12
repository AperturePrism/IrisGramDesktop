#!/usr/bin/env python3
"""Syntax-check the AyuGram sources using CMake's compile database.

A full app build takes hours, so a signature mismatch in the fork is worth
catching in minutes. This runs `clang -fsyntax-only` over the translation
units under SourceFiles/ayu/ with the exact flags CMake would use.

Usage: syntax-check-ayu.py <path/to/compile_commands.json>
"""

from __future__ import annotations

import json
import shlex
import subprocess
import sys
from pathlib import Path

# Flags that only make sense for a real compile, not a syntax check.
_DROP_WITH_VALUE = {"-o", "-MF", "-MT", "-MQ"}
_DROP_BARE = {"-c"}


def strip_to_syntax_only(args: list[str]) -> list[str]:
    out: list[str] = []
    skip_next = False
    for arg in args:
        if skip_next:
            skip_next = False
            continue
        if arg in _DROP_WITH_VALUE:
            skip_next = True
            continue
        if any(arg.startswith(f"{flag}=") for flag in _DROP_WITH_VALUE):
            continue
        if arg in _DROP_BARE:
            continue
        out.append(arg)

    # Insert right after the compiler driver.
    out.insert(1, "-fsyntax-only")
    return out


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: syntax-check-ayu.py <compile_commands.json>", file=sys.stderr)
        return 2

    db_path = Path(sys.argv[1])
    entries = json.loads(db_path.read_text(encoding="utf-8"))
    targets = {
        entry["file"]: entry
        for entry in entries
        if "/SourceFiles/ayu/" in entry.get("file", "")
    }

    if not targets:
        print("no AyuGram translation units in the compile database")
        return 0

    print(f"checking {len(targets)} AyuGram translation units")
    failures: list[tuple[str, str]] = []

    for index, path in enumerate(sorted(targets), 1):
        entry = targets[path]
        command = entry.get("command")
        if command:
            args = shlex.split(command)
        else:
            args = [entry["compiler"]] + list(entry.get("arguments", []))

        result = subprocess.run(
            strip_to_syntax_only(args),
            capture_output=True,
            text=True,
        )
        status = "ok" if result.returncode == 0 else "FAIL"
        print(f"[{index}/{len(targets)}] {status} {Path(path).name}")
        if result.returncode != 0:
            failures.append((path, result.stderr))

    if not failures:
        print("all AyuGram sources parse")
        return 0

    print(f"\n{len(failures)} file(s) failed:")
    for path, error in failures[:10]:
        print(f"\n--- {path}")
        print(error[:2000])
    return 1


if __name__ == "__main__":
    sys.exit(main())
