"""Local build only. Adjust Milk Spray poses on single-block SE clips."""
from math import radians, sin, sqrt
from struct import pack_into, unpack_from

# Clavicles through forearms, hands, twist bones and fingers. Leave the spine,
# feet, magic nodes and camera in the original movement animation.
ARMS = (*range(27, 33), 38, 39, *range(52, 60), *range(67, 97))


def tracks(clip, rotations=None):
    # The local fixups link the spline header to masks and packed transform data.
    start, local, glob = unpack_from('<III', clip, clip.index(b'__data__') + 20)
    pointers = dict(unpack_from('<II', clip, start+i) for i in range(local, glob-7, 8))
    # The XPMSSE clips have extra data before the animation. Some earlier
    # pointers also match, so check the bone count before choosing a layout.
    anim = next(a for a in (224, 240, 304) if a+152 in pointers and a+104 in pointers
                and unpack_from('<I', clip, start+a+24)[0] in (99, 156, 242))
    count, floats = unpack_from('<II', clip, start+anim+24)
    blocks, _, mask_size = unpack_from('<III', clip, start+anim+60)
    if clip[16] != 8 or blocks != 1 or count not in (99, 156, 242) or floats not in (0, 4):
        raise ValueError("Expected a single-block SE animation")
    masks = start + pointers[anim+152]
    boundary = start + pointers[anim+104]
    at = masks + mask_size
    end = masks + unpack_from('<I', clip, boundary)[0]

    def spline():
        nonlocal at
        last, degree = unpack_from('<HB', clip, at)
        at += 3 + last + degree + 2  # Header and knot times.
        return last + 1

    def vector(mask):
        nonlocal at
        curves = (mask >> 4).bit_count()
        points = spline() if curves else 0
        at = (at + 3) & ~3
        at += (mask & 15).bit_count()*4 + curves*(8 + points*2)
        at = (at + 3) & ~3

    chunks = []
    for i in range(count):
        mask = masks + 4*i
        codec, pos, rot, scale = clip[mask:mask+4]
        if codec != 0x45:
            raise ValueError("Expected 16-bit vectors and 40-bit rotations")
        before = at
        vector(pos)
        points = spline() if rot >> 4 else int(bool(rot))
        if rotations is not None:
            rotations[i] = range(at, at + 5*points, 5)
        first = clip[at:at+5] if points else b''
        at = (at + 5*points + 3) & ~3
        vector(scale)
        chunks.append((mask, before, at, first))
    if at != end:
        raise ValueError("Unexpected transform block size")
    return chunks, boundary, start + anim


def face_forward(standing):
    # One degree of counterturn across the spine centers the emitters in game.
    # Keep the idle's breathing motion and hip sway.
    rotations = {}
    tracks(standing, rotations)
    clip = bytearray(standing)
    z = round(2047 + 2047 * sqrt(2) * sin(radians(-1 / 3) / 2))
    for joint, count in ((24, 20), (25, 18), (26, 18)):
        if len(rotations[joint]) != count:
            raise ValueError("Unexpected standing spine spline")
        for at in rotations[joint]:
            # 40-bit quaternion with positive W omitted. Only replace Z.
            if clip[at+4] >> 4 != 3:
                raise ValueError("Unexpected standing spine rotation")
            pack_into('<H', clip, at+3, 0x3000 | z)
    return clip


def arm_pose(standing):
    pose = {}
    for i, (mask, begin, _, first) in enumerate(tracks(standing)[0]):
        if i in ARMS:
            position = standing[mask+1]
            if position > 7 or len(first) != 5:
                raise ValueError("Standing pose needs constant arm lengths and a rotation")
            # Hold the first rotation. Each packed quaternion ends on a 4-byte boundary.
            translation = standing[begin:begin+4*position.bit_count()]
            pose[i] = (bytes([0x45, position, 15, 0]), translation + first + bytes(3))
    return pose


def apply_pose(source, pose):
    clip = bytearray(source)
    parts, boundary, anim = tracks(clip)
    begin, end = parts[0][1], parts[-1][2]
    body = bytearray()
    for i, (mask, lo, hi, _) in enumerate(parts):
        if i in pose:
            clip[mask:mask+4], transform = pose[i]
            body.extend(transform)
        else:
            body.extend(source[lo:hi])
    # Keep any float tracks directly after the transforms. Pad inside the
    # existing allocation so no Havok file pointers need to move.
    if len(body) > end - begin:
        raise ValueError("Pose does not fit this animation")
    offset = parts[0][0]
    size = unpack_from('<I', clip, offset-16)[0]
    if boundary != offset-16 or offset+size != end:
        raise ValueError("Unexpected float track offset")
    limit = offset + unpack_from('<I', clip, anim+160)[0]
    pack_into('<I', clip, boundary, begin + len(body) - offset)
    clip[begin:limit] = (body + source[end:limit]).ljust(limit-begin, b'\0')
    return clip
