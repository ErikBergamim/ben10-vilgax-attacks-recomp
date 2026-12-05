#!/usr/bin/env python3
"""Check local prerequisites for the Xbox 360 recomp workspace."""

from __future__ import annotations

import pathlib
import re
import shutil
import subprocess
import sys
import os


ROOT = pathlib.Path(__file__).resolve().parents[1]


def version(
    command: str, args: list[str], minimum: tuple[int, int] | None = None
) -> tuple[int, str]:
    path = shutil.which(command)
    if not path:
        return 1, f"{command}: missing"
    result = subprocess.run([path, *args], capture_output=True, text=True, check=False)
    output = (result.stdout or result.stderr).strip().splitlines()
    line = output[0] if output else "version unknown"
    if result.returncode != 0:
        return 1, f"{command}: failed to query version"
    if minimum is not None:
        match = re.search(r"(\d+)\.(\d+)", line)
        found = tuple(map(int, match.groups())) if match else None
        if found is None or found < minimum:
            return 1, f"{command}: requires version {minimum[0]}.{minimum[1]}+ ({line})"
    return 0, f"{command}: {line}"


def main() -> int:
    local_bin = ROOT / ".tools" / "bin"
    os.environ["PATH"] = f"{local_bin}{os.pathsep}{os.environ.get('PATH', '')}"
    checks = [
        ("git", ["--version"], None),
        ("cmake", ["--version"], (3, 25)),
        ("clang++", ["--version"], (20, 0)),
        ("ninja", ["--version"], None),
        ("python3", ["--version"], None),
    ]
    failed = False
    for command, args, minimum in checks:
        code, message = version(command, args, minimum)
        print(message)
        failed |= code != 0

    recomp = ROOT / "toolchain" / "ReXGlue" / "CMakeLists.txt"
    xex = ROOT / "private" / "default.xex"
    print(f"ReXGlue SDK: {'present' if recomp.exists() else 'missing'}")
    print(f"Local XEX: {'present' if xex.is_file() else 'not provided yet'}")
    if not recomp.exists():
        failed = True

    if failed:
        print("\nInstall Git, CMake 3.25+, Clang 20+, and Ninja, then run this checker again.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
