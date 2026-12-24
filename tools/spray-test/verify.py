"""Inspect the resulting QA mod, including all record owners and animation paths."""
from pathlib import Path
from struct import unpack_from
import sys

root = Path(sys.argv[1])
data = (root/'MMESprayTest.esp').read_bytes()
offset = 0
records = {}
groups = 0
while offset < len(data):
    kind, size, flags, form, _, version = unpack_from('<4s5I', data, offset)
    if kind == b'GRUP':
        assert offset + size <= len(data)
        groups += 1
        offset += 24
        continue
    assert version == 44 and flags == 0 and form not in records
    records[form] = kind
    offset += 24 + size
assert offset == len(data)
assert records.pop(0) == b'TES4'
assert len(records) + groups == unpack_from('<I', data, 34)[0]
assert records == {0x1000800+i: kind for i, kind in enumerate(
    [b'PROJ', b'MGEF', None, b'MGEF', b'SPEL', b'SPEL', b'FACT']) if kind}
assert {p.stem for p in (root/'Scripts').glob('*.pex')} == {'MMESprayControl','MMESprayHit','MMESprayTests'}
assert (root/'Textures/MaMi/FluidA.dds').exists()
assert (root/'Meshes/MaMi/MaMi_MilkStreamProjectile_01.nif').exists()
clips = list(root.rglob('*.hkx'))
assert clips and all(p.read_bytes()[16] == 8 for p in clips)
print(f'{len(records)} new records, no overrides, {len(clips)} 64-bit clips')
