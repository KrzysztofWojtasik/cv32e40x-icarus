#!/usr/bin/env python3
"""Convert CV32E40X with all six XIF channels flattened into plain Verilog ports."""
from pathlib import Path
import subprocess
import re

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT / 'upstream'
RTL = REPO / 'rtl'
PATCH = ROOT / 'build' / 'patch'
OUT = ROOT / 'rtl' / 'cv32e40x_icarus_xif.v'

files = []
for line in (REPO / 'cv32e40x_manifest.flist').read_text().splitlines():
    line = line.strip()
    if not line or line.startswith(('//', '#', '+')) or not line.endswith('.sv'):
        continue
    if 'rvfi' in line.lower() or Path(line).name == 'cv32e40x_wrapper.sv':
        continue
    path = Path(line.replace('${DESIGN_RTL_DIR}', str(RTL))).resolve()
    if not path.is_file():
        raise FileNotFoundError(path)
    if path.name == 'cv32e40x_mpu.sv':
        files += [str(PATCH / 'cv32e40x_mpu_if.sv'), str(PATCH / 'cv32e40x_mpu_lsu.sv')]
    elif (PATCH / path.name).is_file():
        files.append(str(PATCH / path.name))
    else:
        files.append(str(path))
files.append(str(ROOT / 'rtl_source' / 'cv32e40x_icarus_xif_wrapper.sv'))

cmd = ['sv2v', '-I', str(RTL / 'include'), '-I', str(REPO / 'bhv'),
       '-I', str(REPO / 'bhv' / 'include'), *files]
OUT.parent.mkdir(exist_ok=True)
with OUT.open('w') as stream:
    subprocess.run(cmd, check=True, stdout=stream)

# Normalize file paths emitted by sv2v, if present, for reproducibility.
text = OUT.read_text()
text = re.sub(r'/[^"\n ]+/rtl_source/cv32e40x_icarus_xif_wrapper\.sv',
              'rtl_source/cv32e40x_icarus_xif_wrapper.sv', text)
OUT.write_text(text)
if not re.search(r'^module\s+cv32e40x_icarus_xif_wrapper\b', text, re.M):
    raise RuntimeError('No flattened XIF wrapper was generated')
print(f'Converted {len(files)} source files -> {OUT}')
