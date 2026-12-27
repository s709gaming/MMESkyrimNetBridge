"""Read only the requested motion clips from the local SE game."""
from struct import unpack, unpack_from


def _unpack_clip(raw):
    # SE stores these HKX files in single-block LZ4 frames.
    size, header, length = unpack_from('<I7sI', raw)
    if (header != b'\x04\x22\x4d\x18\x60\x40\x82' or size > 65536 or
            length + 19 != len(raw) or raw[-4:] != bytes(4)):
        raise ValueError('Unexpected SE animation frame')
    block = raw[15:-4]
    out = bytearray()
    at = 0

    def extended(count):
        nonlocal at
        if count == 15:
            while True:
                extra = block[at]
                at += 1
                count += extra
                if extra < 255:
                    break
        return count

    while at < length:
        token = block[at]
        at += 1
        literals = extended(token >> 4)
        out.extend(block[at:at+literals])
        at += literals
        if at == length:
            break
        distance = unpack_from('<H', block, at)[0]
        at += 2
        count = extended(token & 15) + 4
        if not 0 < distance <= len(out) or len(out) + count > size:
            raise ValueError('Invalid animation match')
        # A match can overlap itself.
        start = len(out) - distance
        seq = out[start:start+count]
        out.extend((seq * ((count + distance - 1) // distance))[:count])
    if len(out) != size:
        raise ValueError('Unexpected animation size')
    return bytes(out)


def vanilla_clips(game, names, *, first_person=False):
    clips = {}
    folder = b'meshes\\actors\\character\\' + (b'_1stperson\\' if first_person else b'') + b'animations'
    with (game/'Data/Skyrim - Animations.bsa').open('rb') as archive:
        tag, version, offset, flags, dirs, _, _, name_size, _ = unpack('<4s8I', archive.read(36))
        if tag != b'BSA\0' or version != 105 or flags & 3 != 3:
            raise ValueError('Expected the SE animations archive')
        archive.seek(offset)
        counts = [unpack('<QIIQ', archive.read(24))[1] for _ in range(dirs)]
        records = {}
        index = 0
        for count in counts:
            directory = archive.read(archive.read(1)[0]).rstrip(b'\0').lower()
            if directory == folder:
                for i in range(count):
                    records[index+i] = unpack('<QII', archive.read(16))[1:]
            else:
                archive.seek(count * 16, 1)
            index += count
        files = archive.read(name_size).lower().split(b'\0')
        for i, (length, offset) in records.items():
            name = files[i].decode('ascii')
            if name not in names:
                continue
            archive.seek(offset)
            raw = archive.read(length & 0x3fffffff)
            if flags & 0x100:
                raw = raw[raw[0]+1:]
            compressed = bool(flags & 4) != bool(length & 0x40000000)
            clips[name] = _unpack_clip(raw) if compressed else raw
    if missing := set(names) - clips.keys():
        raise ValueError(f'Missing SE animations: {sorted(missing)}')
    return clips
