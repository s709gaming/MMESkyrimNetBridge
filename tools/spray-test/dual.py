"""Build two synchronized stream visuals on one projectile and hit volume."""
from hashlib import sha256
from struct import pack, unpack_from

SOURCE = '85e479162b861e08cd717824f8ce8577ba7931260ab7991a6bb94f66ef636359'

def twin_stream(data, left=0.0, spacing=18.0, reach=1.0, burst=False):
    # Block indices below belong only to this texture-fixed Martial Milk mesh.
    if sha256(data).hexdigest() != SOURCE:
        raise ValueError("Expected Martial Milk 0.1.1 texture-fixed stream mesh")
    pos = data.index(b'\n') + 10

    def read(fmt):
        nonlocal pos
        value = unpack_from('<' + fmt, data, pos)[0]
        pos += len(pack('<' + fmt, value))
        return value

    def skip_strings(count, fmt):
        nonlocal pos
        for _ in range(count):
            length = read(fmt)
            pos += length

    count = read('I')
    read('I')
    skip_strings(3, 'B')
    skip_strings(read('H'), 'I')
    table = pos
    types = [read('H') for _ in range(count)]
    sizes = [read('I') for _ in range(count)]
    strings = read('I')
    read('I')
    skip_strings(strings, 'I')
    assert read('I') == 0
    start = pos
    blocks = []
    for size in sizes:
        blocks.append(bytearray(data[pos:pos+size]))
        pos += size

    # Replace the secondary droplets with a second strip system. Keep its own
    # name, animation controller chain and shader controller for engine playback.
    for i in range(96, 114):
        j = i + 18
        types[j] = types[i]
        old = blocks[j]
        block = blocks[j] = blocks[i].copy()
        if i in (96, 97, 99):
            block[:12] = old[:12]
        if i == 96:
            block[76:80] = pack('<I', 115)
        elif i == 97:
            for offset in [72, 89, 93, *range(110, 162, 4)]:
                ref = unpack_from('<I', block, offset)[0]
                assert 98 <= ref <= 113, (offset, ref)
                block[offset:offset+4] = pack('<I', ref + 18)
        elif i >= 101:
            block[8:12] = pack('<I', 115)
            if i == 101:
                block[14:18] = pack('<I', 120)
            if i == 104:
                block[69:73] = pack('<I', 114)
    # The original palette still names the vanilla stream. Bind it to the
    # actual node names used by the controller sequence and emitter.
    for suffix in (b"-Emitter", b""):
        old = b"pStringyVomit" + suffix
        new = b"pMilkStream" + suffix
        blocks[93] = blocks[93].replace(pack("<I",len(old))+old, pack("<I",len(new))+new)
    assert b"pStringyVomit" not in blocks[93]
    # Match birth rate, visibility and fade timing on both sides.
    for key in (47, 49, 51):
        blocks[key+24] = blocks[key].copy()
    blocks[59][10:14] = blocks[35][10:14]
    # Suppress the original asymmetric splash at the casting hand.
    for key in range(5):
        offset = 12 + 16 * key
        blocks[89][offset:offset+4] = pack("<f", 0)
    for node, x in [(96, left), (114, left+spacing)]:
        blocks[node][16:20] = pack('<f', x)
    # Scale speed and variation together, preserving spacing and spray duration.
    for emitter in (104, 122):
        for offset in (13,17):
            value = unpack_from('<f', blocks[emitter], offset)[0]
            assert value in (2000,1404)
            blocks[emitter][offset:offset+4] = pack('<f', value * reach)
    if burst:
        # A Lance travels up to 6400 / 5000 = 1.28 seconds. Start both strips
        # together and leave a short, dense trail behind the moving missile.
        for node, controller, rate, visibility, alpha, emitter in (
                (96,35,47,49,51,104), (114,59,71,73,75,122)):
            blocks[node][28:64] = pack('<9f',1,0,0, 0,0,-1, 0,1,0)
            blocks[controller][10:14] = pack('<f',0)
            blocks[rate][12:16] = pack('<f',180)
            blocks[rate][24:32] = pack('<ff',1.28,180)
            blocks[rate][40:44] = pack('<f',1.33)
            blocks[visibility][13:17] = pack('<f',1.33)
            blocks[alpha][24:28] = pack('<f',1.28)
            blocks[emitter][13:21] = pack('<ff',1100,140)
            blocks[emitter][61:69] = pack('<ff',.11,.015)
    tables = pack(f'<{count}H{count}I', *types, *map(len, blocks))
    return data[:table] + tables + data[table+len(tables):start] + b''.join(blocks) + data[pos:]
