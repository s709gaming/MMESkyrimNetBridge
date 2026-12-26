"""Local build only. Replace selected arm tracks in SE spline animations."""
from math import atan2, pi, radians, sin, sqrt
from struct import pack_into, unpack_from

# Clavicles through forearms, hands, twist bones and fingers. Leave the spine,
# feet, magic nodes and camera in the original movement animation.
LEFT = (*range(27, 30), 38, *range(52, 56), *range(67, 82))
RIGHT = (*range(30, 33), 39, *range(56, 60), *range(82, 97))
ARMS = LEFT + RIGHT


def tracks(clip, rotations=None):
    (parts, boundary, anim, _), = track_blocks(clip, rotations)
    return parts, boundary, anim


def track_blocks(clip, rotations=None):
    # The local fixups link the spline header to masks and packed transform data.
    start, local, glob = unpack_from('<III', clip, clip.index(b'__data__') + 20)
    pointers = dict(unpack_from('<II', clip, start+i) for i in range(local, glob-7, 8))
    # The XPMSSE clips have extra data before the animation. Some earlier
    # pointers also match, so check the bone count before choosing a layout.
    anim = next(a for a in (224, 240, 304) if a+152 in pointers and a+104 in pointers
                and unpack_from('<I', clip, start+a+24)[0] in (99, 156, 242))
    count, floats = unpack_from('<II', clip, start+anim+24)
    blocks, _, mask_size = unpack_from('<III', clip, start+anim+60)
    if clip[16] != 8 or blocks not in (1, 2) or floats not in (0, 4) or mask_size != 4*count + floats:
        raise ValueError("Expected a supported SE spline animation")
    data = start + pointers[anim+152]
    boundary = start + pointers[anim+104]
    offsets = unpack_from(f'<{blocks}I', clip, start + pointers[anim+88])
    size = unpack_from('<I', clip, start+anim+160)[0]
    if offsets[0] or boundary != data-16 or data+size > start+local:
        raise ValueError("Unexpected spline offsets")
    for i, (offset, limit) in enumerate(zip(offsets, (*offsets[1:], size))):
        masks = data + offset
        field = boundary + 4*i
        end = masks + unpack_from('<I', clip, field)[0]
        if not masks + mask_size <= end <= data + limit:
            raise ValueError("Invalid transform block")
        yield _parts(clip, count, masks, mask_size, end, rotations), field, start + anim, data + limit


def _parts(clip, count, masks, mask_size, end, rotations):
    at = masks + mask_size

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
    return chunks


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


def rotation(clip, at):
    # Havok stores three 12-bit values and the index/sign of the omitted one.
    raw = int.from_bytes(clip[at:at+5], 'little')
    values = [(((raw >> s) & 0xfff) - 2047) / (2047 * sqrt(2)) for s in (0, 12, 24)]
    missing = sqrt(1 - sum(v*v for v in values))
    values.insert((raw >> 36) & 3, -missing if raw & (1 << 38) else missing)
    return values


def heading(x, y, z, w):
    return atan2(2*(w*z + x*y), 1 - 2*(y*y + z*z))


def aim_forward(clip):
    # Vanilla aims a hand past a turned shoulder. Counterturn the spine for
    # chest aiming without changing the center of mass, legs or free arm.
    keys = {}
    for _ in track_blocks(clip, keys):
        turns = [heading(*rotation(clip, at)) for at in keys[4]]
        for joint in (24, 25, 26, 35, 36):
            points = keys[joint]
            for k, at in enumerate(points):
                if clip[at+4] >> 4 != 3:
                    raise ValueError('Expected positive W on the player torso')
                # Spread the counterturn across three joints. Remove the
                # neck and head's original correction for the turned shoulder.
                z = 2047
                if joint <= 26:
                    t = (k / (len(points)-1) if len(points) > 1 else 0.5) * (len(turns)-1)
                    i = int(t)
                    turn = turns[i] + (turns[min(i+1, len(turns)-1)] - turns[i]) * (t-i)
                    turn = max(-pi/2, min(pi/2, turn))
                    z -= round(2047 * sqrt(2) * sin(turn/6))
                pack_into('<H', clip, at+3, 0x3000 | z)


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
    for parts, boundary, _, limit in track_blocks(source):
        begin, end = parts[0][1], parts[-1][2]
        body = bytearray()
        for i, (mask, lo, hi, _) in enumerate(parts):
            if i in pose:
                clip[mask:mask+4], transform = pose[i]
                body.extend(transform)
            else:
                body.extend(source[lo:hi])
        # The two-block idles have a relative float offset per block. Pad
        # within each allocation so later blocks and annotations stay put.
        if len(body) > end - begin:
            raise ValueError("Pose does not fit this animation")
        pack_into('<I', clip, boundary, begin + len(body) - parts[0][0])
        clip[begin:limit] = (body + source[end:limit]).ljust(limit-begin, b'\0')
    return clip
