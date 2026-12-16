# CV32E40X + Icarus, XIF-enabled wrapper (experimental)

This add-on is intended to be unpacked in the root of the existing
`cv32e40x-icarus` repository, next to `scripts/build.sh` and `upstream.ref`.

## What it contains

- `rtl_source/cv32e40x_icarus_xif_wrapper.sv`: a SystemVerilog adapter that
  instantiates CV32E40X with `X_EXT=1` and converts six XIF interfaces to
  plain packed Verilog ports for a fixed 32-bit / two-register-source configuration.
- `scripts/convert_xif.py`: builds `rtl/cv32e40x_icarus_xif.v` using the existing
  MPU/align-check patches from `scripts/prepare.py`.
- `scripts/build_xif.sh`: rebuilds the known-good baseline and checks the
  XIF-enabled wrapper with Icarus, including a 5+7 smoke test.
- `tb/icarus_xif_smoke.v`: standalone Verilog testbench. Its XIF responder does
  **not** recognize custom instructions; it returns idle/no-accept responses.
- `.github/workflows/test-xif.yml`: CI test for the additional variant.

## Run

```sh
bash scripts/build_xif.sh
```

Expected final line, if the conversion and simulation work:

```
PASS: XIF-enabled wrapper elaborates and executes baseline program
```

The independently reusable flattened RTL is `rtl/cv32e40x_icarus_xif.v`.
To use it, instantiate `cv32e40x_icarus_xif_wrapper` and drive all XIF input
ports through a real coprocessor or an appropriate idle responder.

## Validation and limitations

This add-on has **not** been run end-to-end in a Linux environment with `sv2v`
0.0.13 and `iverilog`. The Python and Bash files passed syntax checks. The
first real build may expose conversion or interface-specific differences.
Keep the existing baseline `X_EXT=0` test unchanged.

An ordinary RISC-V 5+7 PASS at `X_EXT=1` demonstrates only the baseline core
execution; it **does not** validate a custom instruction or the full XIF
ready/valid/commit/result protocol. Implement and test a custom instruction
as a separate, subsequent milestone.

The XIF packed port widths are fixed based on the documented interface
configuration (X_NUM_RS=2; X_ID_WIDTH=4; X_MEM_WIDTH=X_RFR_WIDTH=X_RFW_WIDTH=32).
Review and update these widths if the upstream interface or these parameters
change. Preserve upstream license notices in the generated distribution.
