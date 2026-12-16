# CV32E40X for Icarus Verilog

A distribution of the OpenHW CV32E40X RISC-V processor adapted for simulation with Icarus Verilog, including functional CORE-V-XIF support for custom instructions.

The repository provides pre-generated Verilog RTL, a reusable CPU wrapper, an example external coprocessor, simulation tests and an automated upstream update process. Users of the generated RTL do not need sv2v or the OpenHW verification environment.

## Quick start

On Ubuntu or Ubuntu under WSL:

```bash
sudo apt update
sudo apt install -y git iverilog
git clone https://github.com/KrzysztofWojtasik/cv32e40x-icarus.git
cd cv32e40x-icarus
mkdir -p build

iverilog -g2012 -s icarus_xif_custom_test \
  -o build/xif_custom.vvp \
  rtl/cv32e40x_icarus_xif.v \
  examples/xif_custom_add.v \
  tb/icarus_xif_custom_test.v

vvp build/xif_custom.vvp
```

Expected success message:

```text
PASS: custom-0 XIF issue/commit/result and OBI store
```

## Integrating the processor

Use `rtl/cv32e40x_icarus_xif.v` and instantiate `cv32e40x_icarus_xif_wrapper`. This module is independent of the testbench and example coprocessor. Connect the clock, reset, instruction and data OBI interfaces, control inputs and XIF ports. The supplied testbench demonstrates these connections.

Compile your own design with:

```bash
iverilog -g2012 -s my_testbench -o build/simulation.vvp \
  rtl/cv32e40x_icarus_xif.v my_coprocessor.v my_testbench.v
vvp build/simulation.vvp
```

Replace the example file and module names with your own. The generated wrapper has a fixed configuration: `X_EXT=1`, two source operands, 4-bit XIF instruction IDs, and 32-bit memory and register data widths. The configured PMA main-memory window is `0x00000000`–`0x00000fff`. Other configurations require regeneration and testing.

### CORE-V-XIF ports

Directions are relative to the CPU wrapper.

| Channel | CPU outputs | CPU inputs |
| --- | --- | --- |
| Compressed | `xif_compressed_valid_o`, `xif_compressed_req_o[21:0]` | `xif_compressed_ready_i`, `xif_compressed_resp_i[32:0]` |
| Issue | `xif_issue_valid_o`, `xif_issue_req_o[110:0]` | `xif_issue_ready_i`, `xif_issue_resp_i[8:0]` |
| Commit | `xif_commit_valid_o`, `xif_commit_o[4:0]` | — |
| Memory | `xif_mem_ready_o`, `xif_mem_resp_o[7:0]` | `xif_mem_valid_i`, `xif_mem_req_i[81:0]` |
| Memory result | `xif_mem_result_valid_o`, `xif_mem_result_o[37:0]` | — |
| Result | `xif_result_ready_o` | `xif_result_valid_i`, `xif_result_i[59:0]` |

Packed field layout for the supplied configuration:

- Issue request: instruction `[110:79]`, mode `[78:77]`, ID `[76:73]`, rs2 `[72:41]`, rs1 `[40:9]`, operand-valid `[8:7]`, ECS `[6:1]`, ECS-valid `[0]`.
- Issue response: accept `[8]`, writeback `[7]`, remaining options `[6:0]`.
- Commit: ID `[4:1]`, kill `[0]`.
- Result: ID `[59:56]`, data `[55:24]`, rd `[23:19]`, write enable `[18]`, remaining fields `[17:0]`.

See the wrapper source, example coprocessor and upstream `rtl/cv32e40x_if_xif.sv` for details. Review the packed layout whenever the upstream interface or configuration changes.

### Custom instruction example

`examples/xif_custom_add.v` implements a custom-0 addition instruction. The functional test executes instruction word `0x0020818b` with operands 5 and 7, receives the coprocessor result and checks an OBI store of 12 to address `0x100`. It exercises issue, commit and result transactions. The example is not a general-purpose XIF coprocessor and does not implement compressed or memory offloads or general concurrent transactions.

## Rebuilding from upstream sources

```bash
bash scripts/install-tools.sh
bash scripts/build_xif.sh
```

The installation script installs the required tools, including sv2v v0.0.13. The build uses the upstream revision recorded in `upstream.ref` and generates both RTL variants. It runs the standard RISC-V smoke test, the XIF-enabled baseline test and the custom instruction test. A missing success marker causes the build to fail.

To rebuild only the original baseline configuration (`X_EXT=0`):

```bash
bash scripts/build.sh
```

## Compatibility changes

The original SystemVerilog RTL requires adaptation before it can be used in Icarus Verilog:

- The alignment-check module's default structure types are adjusted for sv2v compatibility.
- The MPU is specialized into instruction-fetch and load/store variants so the converter does not analyze inactive generate branches containing fields absent from the selected structure type.
- The manifest is filtered to omit verification-only sources while retaining the required register-file wrapper and simulation clock-gating model.
- A concrete wrapper instantiates the processor and flattens SystemVerilog XIF interfaces into ordinary Verilog ports.
- A single explicitly configured PMA region avoids a zero-repeat concatenation and permits instruction fetches from the test memory region.
- The testbench releases reset before enabling instruction fetch.
- Generated diagnostic paths are normalized to support reproducible CI builds across machines.

The preparation scripts generate patched copies rather than requiring users to edit the upstream checkout manually.

## Repository structure

| Path | Purpose |
| --- | --- |
| `rtl/cv32e40x_icarus_xif.v` | Reusable generated XIF-enabled CPU RTL |
| `rtl/cv32e40x_icarus_smoke.v` | Generated baseline RTL including its smoke testbench |
| `rtl_source/cv32e40x_icarus_xif_wrapper.sv` | Source of the flattened CPU wrapper |
| `examples/xif_custom_add.v` | Example custom instruction coprocessor |
| `tb/` | Baseline and functional XIF testbenches |
| `scripts/prepare.py` | Compatibility transformations |
| `scripts/convert.py`, `scripts/convert_xif.py` | RTL conversion |
| `scripts/build.sh`, `scripts/build_xif.sh` | Build and simulation tests |
| `upstream.ref` | Pinned upstream revision |
| `.github/workflows/` | CI and automated updates |

## Automated upstream updates

The scheduled update workflow checks upstream semantic-version release tags weekly. It can also be started manually from the GitHub Actions tab. When the selected upstream revision differs from `upstream.ref`, it regenerates both RTL variants and runs the baseline and functional XIF tests. A successful candidate is submitted as a pull request; a failed conversion or test blocks publication of the candidate.

Repository settings must permit GitHub Actions to create pull requests. Review changes and successful CI checks before merging. The pinned revision in `upstream.ref` is the authoritative version of the upstream source used by the repository. Future releases may require changes to the compatibility scripts or wrapper.

## Verification status and limitations

Local tests have demonstrated standard instruction execution and a functional custom-0 instruction through CORE-V-XIF in Icarus Verilog. The generated core is suitable for development and simulation of custom arithmetic instructions in the tested configuration.

These tests are not equivalent to the complete OpenHW regression suite or full XIF protocol compliance verification. The fixed hardware configuration, PMA window and limited coverage of compressed, memory and concurrent offloads should be considered when extending the design. Changes to the upstream RTL or configuration require regeneration and validation.

## Upstream and licensing

- Upstream RTL: https://github.com/openhwfoundation/cv32e40x
- User manual: https://docs.openhwgroup.org/projects/cv32e40x-user-manual/en/latest/
- sv2v: https://github.com/zachjs/sv2v

The CV32E40X RTL is developed by OpenHW and its contributors. The upstream copyright and applicable license notices, including Solderpad Hardware License notices, must be preserved when redistributing original or transformed RTL. This repository provides compatibility adaptations and simulation infrastructure; it is not an official OpenHW distribution.
