# CV32E40X on Icarus — reproducible smoke-test distribution

**Status:** bootstrap project for the *previously user-tested* upstream commit `d952cd63`, sv2v `v0.0.13`, `X_EXT=0`. The generated single file includes the **smoke-test wrapper**. It is **not a standalone reusable XIF-enabled IP**. This starter kit itself has **not** been run end-to-end in a clean environment.

## Quick start (Ubuntu/WSL)

```bash
bash scripts/install-tools.sh
bash scripts/build.sh
```

Expected output contains `PASS: CPU obliczyl 5 + 7 = 12`. Look at `build/simulation.log` and `build/wave.vcd`.

Outputs: `rtl/cv32e40x_icarus_smoke.v` (converted SystemVerilog plus testbench), `build/core.vvp`, and `build/wave.vcd`.

## Publishing

Run `bash scripts/build.sh`, then `git add rtl/cv32e40x_icarus_smoke.v` and commit it along with the source files. Team members can execute this pre-generated test without installing sv2v:

```bash
mkdir -p build
iverilog -g2012 -s icarus_top -o build/core.vvp rtl/cv32e40x_icarus_smoke.v
vvp build/core.vvp
```

The `build/` directory must exist because `$dumpfile` writes `build/wave.vcd`.

## Automatic upstream updates

`.github/workflows/update.yml` checks release tags matching `cv32e40x_vMAJOR.MINOR.PATCH` or `MAJOR.MINOR.PATCH` weekly and opens a PR **only after successful conversion and smoke test**. `.github/workflows/test.yml` rebuilds and tests each update. Configure GitHub Settings → Actions → General → Workflow permissions to allow Actions to create pull requests. Protect `main` and require review. Release tags or RTL layout can change; in that case the Action must fail and someone must adapt scripts before merging.

## What the scripts do

* `scripts/prepare.py`: uses pristine git sources to generate patched copies of `cv32e40x_align_check`, two MPU module variants (IF/LSU), and changed references in IF/LSU stages. Never patches the clone.
* `scripts/convert.py`: uses OpenHW manifest, patched sources and `tb/icarus_top.sv`, converts with sv2v and writes `rtl/cv32e40x_icarus_smoke.v`.
* `scripts/build.sh`: checkout `upstream.ref`, prepare, convert, elaborate and execute a minimal RISC-V test that checks a `sw` of 12 to address `0x100`.

## Important engineering caveats

1. The original clean upstream reference is pinned to commit `d952cd63`, which is the version that succeeded in the user's previous simulation. Latest upstream releases are **not guaranteed compatible**.
2. This kit has been constructed from the previous successful console transcript and source-layout assumptions but **not independently integration-tested here**. If it fails, do not treat it as a tested release.
3. `X_EXT=0`. Before distributing this as an *IP core with customizable instructions*, create a separate XIF-enabled wrapper with flattened ports, test `X_EXT=1`, and keep the smoke-test wrapper separate.
4. Even passing `5+7=12` is only a smoke test. Not equivalent to OpenHW regression verification.
5. Retain all original copyright and Solderpad licence headers in generated RTL and review upstream licences when redistributing.
