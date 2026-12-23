"""Extend the original cooking pot recipes without changing their IDs."""
from struct import pack, pack_into, unpack_from
import zlib


def records(data):
    pos = 0
    while pos < len(data):
        sig, size, flags, fid = unpack_from('<4sIII', data, pos)
        if sig == b'GRUP':
            pos += 24
            continue
        body = data[pos + 24:pos + 24 + size]
        pos += 24 + size
        if sig in (b'FLST', b'ALCH', b'COBJ'):
            yield sig, fid, zlib.decompress(body[4:]) if flags & 0x40000 else body


def values(body, key):
    pos = 0
    while pos < len(body):
        tag, size = unpack_from('<4sH', body, pos)
        pos += 6
        if tag == key:
            yield body[pos:pos + size]
        pos += size


def milk_ids(data):
    alchemy = set()
    milks = []
    for kind, fid, body in records(data):
        if kind == b'ALCH':
            alchemy.add(fid)
        elif kind == b'FLST' and fid & 0xffffff == 0x5C81C:
            milks = [unpack_from('<I', v)[0] for v in values(body, b'LNAM')]
    if not milks or len(set(milks)) != len(milks) or not set(milks) <= alchemy:
        raise ValueError('Missing, repeated or invalid MME milk')
    return [fid & 0xffffff for fid in milks]


def pasteurize(hf, ids):
    # The reviewed HF file has a single recipe group. MME is its third master.
    start = 24 + unpack_from('<I', hf, 4)[0]
    out = bytearray(hf[:start + 24])
    originals = {}
    for _, fid, body in records(hf):
        ingredient = unpack_from('<I', next(values(body, b'CNTO')))[0] & 0xffffff
        originals[ingredient] = (fid, next(values(body, b'EDID')))
    if len(originals) != 4 or not originals.keys() <= set(ids):
        raise ValueError('Original milk ingredients changed')

    def field(tag, value):
        return pack('<4sH', tag, len(value)) + value

    # Reuse the bottle's local ID for each new recipe so reordering milk is safe.
    used = set()
    for local in [*originals, *sorted(set(ids) - originals.keys())]:
        fid, name = originals.get(local, (0x03000000 | local, f'MME_Pasteurize_{local:06X}\0'.encode()))
        if fid in used or local < 0x800:
            raise ValueError('Invalid milk recipe ID')
        used.add(fid)
        item = 0x02000000 | local
        # GetItemCount on the player >= 1. Hide recipes for missing bottles.
        condition = pack('<B3xfH2xIIIII', 0x60, 1.0, 47, item, 0, 0, 0, 0xffffffff)
        body = (field(b'EDID', name) + field(b'COCT', pack('<I', 1))
                + field(b'CNTO', pack('<II', item, 1)) + field(b'CTDA', condition)
                + field(b'CNAM', pack('<I', 0x01003534)) + field(b'BNAM', pack('<I', 0xA5CB3))
                + field(b'NAM1', pack('<H', 1)))
        out += pack('<4sIIIII', b'COBJ', len(body), 0, fid, 0, 44) + body
    pack_into('<II', out, 34, len(used) + 1, (max(used) & 0xffffff) + 1)
    pack_into('<I', out, start + 4, len(out) - start)
    return bytes(out)
