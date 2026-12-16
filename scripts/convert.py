#!/usr/bin/env python3
"""Convert the OpenHW manifest plus standalone smoke-test wrapper to Verilog."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT / 'upstream'
RTL = REPO / 'rtl'
PATCH = ROOT / 'build' / 'patch'
OUT = ROOT / 'rtl' / 'cv32e40x_icarus_smoke.v'
manifest = REPO / 'cv32e40x_manifest.flist'
files = []
for line in manifest.read_text().splitlines():
    line = line.strip()
    if not line or line.startswith(('//', '#', '+')) or not line.endswith('.sv'):
        continue
    if 'rvfi' in line.lower() or Path(line).name == 'cv32e40x_wrapper.sv':
        continue
    filename = line.replace('${DESIGN_RTL_DIR}', str(RTL))
    orig = Path(filename).resolve()
    if not orig.is_file():
        raise FileNotFoundError(orig)
    name = orig.name
    if name == 'cv32e40x_mpu.sv':
        files += [str(PATCH / 'cv32e40x_mpu_if.sv'), str(PATCH / 'cv32e40x_mpu_lsu.sv')]
    elif (PATCH / name).is_file():
        files.append(str(PATCH / name))
    else:
        files.append(str(orig))
files.append(str(ROOT / 'tb' / 'icarus_top.sv'))
cmd = ['sv2v', '-I', str(RTL / 'include'), '-I', str(REPO / 'bhv'), '-I', str(REPO / 'bhv' / 'include'), *files]
OUT.parent.mkdir(exist_ok=True)
with OUT.open('w') as stream:
    subprocess.run(cmd, check=True, stdout=stream)
print(f'Converted {len(files)} source files -> {OUT}')
# Normalizacja sciezek zapisanych przez sv2v
from pathlib import Path
import re

output = Path("rtl/cv32e40x_icarus_smoke.v")

s = output.read_text()

s = re.sub(
    r"/home/[^\"\n]+/tb/icarus_top\.sv",
    "tb/icarus_top.sv",
    s
)

output.write_text(s)
