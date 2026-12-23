"""Build the SE copies the installer selects automatically. Never edit the inputs."""
from hashlib import sha256
from pathlib import Path
from milk_recipes import milk_ids, pasteurize
import argparse
import struct

MAIN = 'MilkModNEW.esp'
HF = 'MilkModNEW HF.esp'
PUMPS = 'MilkMod_MilkPumpsFancy.esp'
OSTIM = 'ostim-only/' + MAIN
INPUTS = {
    MAIN: '821987a322ecaf8ef3399864d594b429c891b5993525b0c4b2d6f2f8c0f01d5e',
    HF: 'dac88577a0574c4b320e2abb4ad42192c7da643e65fd343018c594446d4e3bb5',
    PUMPS: '4333d299a22379a7117c4d7a8b3d84d7751cc88d52d9a61e3241d96966af7c7c',
    OSTIM: 'a6b81cb57e7234b52a0909703500ae0143cb92eee1f323275247f9cc6f116a0d',
}
BASE = 'fomod/choices/sse/'
SHARED = b'ZaZ-UltimateDataPack\\ZaZCommonWorld_GO.nif\0'
PRIVATE = b'MME-Extensions-Props\\ZaZCommonWorld_GO.nif\0'


def convert(name, data):
    if sha256(data).hexdigest() != INPUTS[name]:
        raise ValueError('Unreviewed plugin revision: ' + name)
    props = statics = 0

    def visit(pos, end):
        nonlocal props, statics
        out = bytearray()
        while pos < end:
            sig, size, flags, form = struct.unpack_from('<4sIII', data, pos)
            header = bytearray(data[pos:pos + 24])
            start = pos + 24
            group = sig == b'GRUP'
            pos = (pos if group else start) + size
            if not start <= pos <= end:
                raise ValueError('Bad record size in ' + name)
            if group:
                body = visit(start, pos)
                struct.pack_into('<I', header, 4, len(body) + 24)
            else:
                body = data[start:pos]
                if struct.unpack_from('<H', header, 20)[0] not in (43, 44):
                    raise ValueError('Unexpected form version in ' + name)
                struct.pack_into('<H', header, 20, 44)
                # Only these uncompressed records need field changes. Keep all
                # other payloads, including compressed navigation data, intact.
                if sig == b'STAT' and name == PUMPS:
                    # SE adds a snow flag and three padding bytes to DNAM.
                    old = b'DNAM\x08\0' + struct.pack('<fI', 90.0, 0)
                    if flags or body.count(old) != 1:
                        raise ValueError('Unexpected pump material')
                    body = body.replace(old, b'DNAM\x0c\0' + old[6:] + bytes(4))
                    statics += 1
                if sig == b'ARMO' and form & 0xffffff == 0x7e3bb:
                    if flags or body.count(SHARED) != 1:
                        raise ValueError('Unexpected world model')
                    body = body.replace(SHARED, PRIVATE)
                    props += 1
                struct.pack_into('<I', header, 4, len(body))
            out.extend(header)
            out.extend(body)
        return out

    result = visit(0, len(data))
    if (statics, props) != (10 if name == PUMPS else 0, int(name in (MAIN, OSTIM))):
        raise ValueError('Incomplete conversion of ' + name)
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('original', type=Path)
    parser.add_argument('stage', type=Path)
    args = parser.parse_args()
    for key in INPUTS:
        source = args.stage / 'fomod/choices' / key if key == OSTIM else args.original / key
        target = args.stage / BASE / key
        if target.resolve() == source.resolve():
            raise ValueError('Refusing to replace the original')
        converted = convert(key, source.read_bytes())
        if key == HF:
            ids = milk_ids((args.original / MAIN).read_bytes())
            if set(ids) != set(milk_ids((args.stage / 'fomod/choices' / OSTIM).read_bytes())):
                raise ValueError('Milk lists differ between frameworks')
            converted = pasteurize(converted, ids)
            print(f'[Pasteurization] {len(ids)} milks, 4 original recipes, {len(ids)-4} added')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(converted)
        print('SE copy ready:', key)
