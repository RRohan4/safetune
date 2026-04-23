# SafeTune

Safe Bayesian optimization for autonomous quadrotor PID autotuning.
A laptop-side Python pipeline proposes PID gains, evaluates them in sim (PyBullet)
and on real hardware (BetaFPV Meteor75 Pro via ESP32 WiFi MSP bridge), and converges
to gains that beat the Betaflight defaults under a SafeOpt safety constraint.

See [`safetune_plan_v2.md`](safetune_plan_v2.md) for the full plan.

## Quick start

Linux/WSL, Python 3.12:

```bash
sudo apt install gfortran liblapack-dev python3-venv python3-dev build-essential
python3 -m venv .venv
source .venv/bin/activate
./scripts/install.sh            # installs deps + runs sanity check
```

`install.sh` does three things beyond `pip install -r requirements.txt`:

1. **Builds GPy from a patched git checkout.** Its PyPI sdist ships stale
   Cython-generated `.c` files that reference `longintrepr.h` (removed in
   Python 3.12), and its `setup.py` hard-pins `numpy<2.0.0`. The installer
   deletes the stale `.c` files (so modern Cython regenerates them from
   `.pyx`) and strips the unnecessary upper pin.
2. **Installs `safeopt` with `--no-deps`** and patches the unmaintained
   0.16 release for modern Python/numpy (`collections.Sequence` →
   `collections.abc.Sequence`, `np.float`/`np.int`/`np.bool` → builtins).
3. **Runs `scripts/check_env.py`** as a sanity check.

The GPy/paramz/safeopt stack is numpy-1.x only, so the whole project pins
`numpy<2` and uses the last pre-numpy-2 commit of `gym-pybullet-drones`
(`df831ee`).

## Phases

1. Sim pipeline — SafeOpt beats baseline in PyBullet.
2. Domain randomization — robustness under mass / thrust / drag / gyro noise.
3. Hardware build — bind radio, solder ESP32 bridge, verify MSP link.
4. Real-world safe BO — transfer sim gains, fine-tune on the drone.
