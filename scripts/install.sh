#!/usr/bin/env bash
# One-shot installer for the SafeTune dependency stack.
# Run from repo root with the venv active: ./scripts/install.sh
#
# The GPy/paramz/safeopt stack is numpy-1.x only, so this installer:
#  1. Installs the numpy<2 stack from requirements.txt.
#  2. Builds GPy from a patched git checkout — its sdist ships stale
#     Cython-generated .c files that reference longintrepr.h (removed in
#     Python 3.12), and its setup.py hard-pins numpy<2.0.0 even though the
#     runtime works with any numpy 1.x. We delete the stale .c files so
#     modern Cython regenerates them from the .pyx sources, and strip the
#     unnecessary upper pin.
#  3. Installs safeopt with --no-deps (upstream pins numpy<2.0, already OK).
set -euo pipefail

PIP="${PIP:-pip}"
BUILD_DIR="${BUILD_DIR:-/tmp/safetune-build}"

$PIP install --upgrade pip wheel setuptools "cython>=3.0"
$PIP install -r requirements.txt

# ---- GPy from patched source ----
mkdir -p "$BUILD_DIR"
if [ ! -d "$BUILD_DIR/GPy" ]; then
    git clone --depth 1 https://github.com/SheffieldML/GPy.git "$BUILD_DIR/GPy"
fi
cd "$BUILD_DIR/GPy"
# Delete stale auto-generated .c files so setuptools+Cython regenerate them.
rm -f GPy/kern/src/stationary_cython.c \
      GPy/kern/src/coregionalize_cython.c \
      GPy/util/choleskies_cython.c \
      GPy/util/linalg_cython.c \
      GPy/models/state_space_cython.c
# Strip the unnecessary numpy upper pin (runtime works on numpy 1.x generally).
sed -i 's/numpy>=1.7,<2.0.0/numpy>=1.7,<2.0/' setup.py
$PIP install --no-build-isolation .
cd - > /dev/null

# ---- safeopt with --no-deps ----
$PIP install --no-deps "safeopt @ git+https://github.com/befelix/SafeOpt.git"

# safeopt 0.16 is unmaintained — patch the installed files for modern Python/numpy:
#  - `from collections import Sequence` (moved to collections.abc in Python 3.10)
#  - `np.float`/`np.int`/`np.bool` (deprecated aliases removed in numpy 1.20+)
SAFEOPT_DIR="$(python -c 'import safeopt, os; print(os.path.dirname(safeopt.__file__))')"
for f in gp_opt.py swarm.py utilities.py; do
    [ -f "$SAFEOPT_DIR/$f" ] || continue
    sed -i \
        -e 's/from collections import Sequence/from collections.abc import Sequence/' \
        -e 's/np\.float)/float)/g' \
        -e 's/np\.bool)/bool)/g' \
        -e 's/np\.int)/int)/g' \
        -e 's/dtype=np\.float,/dtype=float,/g' \
        -e 's/dtype=np\.bool,/dtype=bool,/g' \
        "$SAFEOPT_DIR/$f"
done

python scripts/check_env.py
