#!/usr/bin/env python3
"""Make conversion-only copies of problematic parameterized RTL.
Strictly fail if upstream layout is not what the known-good baseline expects.
"""
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT / 'upstream'
OUT = ROOT / 'build' / 'patch'
OUT.mkdir(parents=True, exist_ok=True)

def git_source(path):
    return subprocess.check_output(['git', '-C', str(REPO), 'show', 'HEAD:' + path], text=True)

def change_default(text, name, value):
    pattern = rf'(parameter\s+type\s+{name}\s*=\s*)\w+'
    text, count = re.subn(pattern, lambda m: m.group(1) + value, text)
    if count != 1:
        raise RuntimeError(f'Parameter not found exactly once: {name}')
    return text

# Before the interface-specialization pass, sv2v analyses typed expressions
# using defaults. Work around invalid field references in the defaults.
align = git_source('rtl/cv32e40x_align_check.sv')
align = change_default(align, 'CORE_REQ_TYPE', 'trans_req_t')
align = change_default(align, 'CORE_RESP_TYPE', 'data_resp_t')
align = change_default(align, 'BUS_RESP_TYPE', 'obi_data_resp_t')
(OUT / 'cv32e40x_align_check.sv').write_text(align)

# MPU's two generate branches require different parameter types. sv2v 0.0.13
# attempts to resolve fields of the inactive branch; specialize both variants.
mpu = git_source('rtl/cv32e40x_mpu.sv')
pattern = (
    r'generate\s+if\s*\(IF_STAGE\)\s*begin\s*:\s*mpu_if'
    r'(?P<if_body>.*?)'
    r'\bend\s+else\s+begin\s*:\s*mpu_lsu'
    r'(?P<lsu_body>.*?)'
    r'\bend\s+endgenerate'
)
match = re.search(pattern, mpu, flags=re.S)
if not match:
    raise RuntimeError('MPU generate layout changed: inspect upstream manually')
for name, branch, types in (
    ('cv32e40x_mpu_if', 'if_body', ('obi_inst_req_t', 'inst_resp_t', 'obi_inst_resp_t')),
    ('cv32e40x_mpu_lsu', 'lsu_body', ('obi_data_req_t', 'data_resp_t', 'data_resp_t')),
):
    code = mpu[:match.start()] + match.group(branch) + mpu[match.end():]
    code, count = re.subn(r'\bmodule\s+cv32e40x_mpu\b', f'module {name}', code)
    if count != 1:
        raise RuntimeError('MPU module declaration changed')
    for key, typ in zip(('CORE_REQ_TYPE', 'CORE_RESP_TYPE', 'BUS_RESP_TYPE'), types):
        code = change_default(code, key, typ)
    (OUT / f'{name}.sv').write_text(code)

for filename, mod in (
    ('cv32e40x_if_stage.sv', 'cv32e40x_mpu_if'),
    ('cv32e40x_load_store_unit.sv', 'cv32e40x_mpu_lsu'),
):
    code = git_source('rtl/' + filename)
    code, count = re.subn(r'(?m)^(\s*)cv32e40x_mpu\s*$', lambda m: m.group(1) + mod, code)
    if count != 1:
        raise RuntimeError(f'MPU instantiation changed: {filename}')
    (OUT / filename).write_text(code)
print('Prepared alignment workaround and two MPU variants.')
