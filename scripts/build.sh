#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v sv2v >/dev/null
command -v iverilog >/dev/null
command -v vvp >/dev/null
if [[ ! -d upstream/.git ]]; then
  git clone https://github.com/openhwfoundation/cv32e40x.git upstream
fi
REF="$(cat upstream.ref)"
git -C upstream fetch --tags origin
# Use exact pinned commit or explicit tag, not a moving branch without recording it.
git -C upstream checkout --detach "$REF"
mkdir -p build rtl
python3 scripts/prepare.py
python3 scripts/convert.py
iverilog -g2012 -s icarus_top -o build/core.vvp rtl/cv32e40x_icarus_smoke.v
set -o pipefail
vvp build/core.vvp | tee build/simulation.log
# Detect absent PASS, even if simulator unexpectedly exits with code zero.
grep -q '^PASS: CPU obliczyl 5 + 7 = 12$' build/simulation.log
printf 'Upstream: %s\n' "$(git -C upstream rev-parse HEAD)"
echo 'PASS: build and smoke test succeeded'
