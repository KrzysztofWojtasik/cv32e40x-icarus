#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Existing proven smoke test also prepares pinned upstream sources and MPU patches.
bash scripts/build.sh
python3 scripts/convert_xif.py
iverilog -g2012 -s cv32e40x_icarus_xif_wrapper \
  -o build/xif_elaborated.vvp rtl/cv32e40x_icarus_xif.v
iverilog -g2012 -s icarus_xif_smoke \
  -o build/xif_smoke.vvp rtl/cv32e40x_icarus_xif.v tb/icarus_xif_smoke.v
vvp build/xif_smoke.vvp | tee build/xif_smoke.log
grep -q '^PASS: XIF-enabled CPU obliczyl 5 + 7 = 12$' build/xif_smoke.log
printf 'PASS: XIF-enabled wrapper elaborates and executes baseline program\n'

iverilog -g2012 -s icarus_xif_custom_test \
  -o build/xif_custom.vvp rtl/cv32e40x_icarus_xif.v \
  examples/xif_custom_add.v tb/icarus_xif_custom_test.v
vvp build/xif_custom.vvp | tee build/xif_custom.log
grep -Fxq 'PASS: custom-0 XIF issue/commit/result and OBI store' build/xif_custom.log
