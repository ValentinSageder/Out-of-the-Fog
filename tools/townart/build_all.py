"""Run every town-art generator (gen_*.py) in this directory.

Usage: python3 tools/townart/build_all.py
Each generator is an independent python3-runnable script that writes its PNGs
into art/Towns/generated/ via common.save().
"""

from __future__ import annotations

import glob
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def main() -> int:
    generators = sorted(glob.glob(os.path.join(HERE, "gen_*.py")))
    if not generators:
        print("no gen_*.py generators found", file=sys.stderr)
        return 1
    failures = []
    for gen in generators:
        name = os.path.basename(gen)
        print(f"== {name} ==")
        result = subprocess.run([sys.executable, gen], cwd=HERE)
        if result.returncode != 0:
            failures.append(name)
    if failures:
        print(f"FAILED: {', '.join(failures)}", file=sys.stderr)
        return 1
    print("all generators OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
