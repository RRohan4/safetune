"""Smoke-test that the SafeTune dependency stack imports cleanly.

Run: python scripts/check_env.py
"""

from __future__ import annotations

import importlib
import sys


REQUIRED = [
    "numpy",
    "scipy",
    "matplotlib",
    "pandas",
    "tqdm",
    "yaml",
    "gymnasium",
    "pybullet",
    "gym_pybullet_drones",
    "GPy",
    "safeopt",
]


def main() -> int:
    failed: list[tuple[str, str]] = []
    for name in REQUIRED:
        try:
            mod = importlib.import_module(name)
            ver = getattr(mod, "__version__", "?")
            print(f"  ok   {name:25s} {ver}")
        except Exception as exc:  # noqa: BLE001
            failed.append((name, str(exc)))
            print(f"  FAIL {name:25s} {exc}")

    if failed:
        print(f"\n{len(failed)} import(s) failed", file=sys.stderr)
        return 1
    print("\nall good")
    return 0


if __name__ == "__main__":
    sys.exit(main())
