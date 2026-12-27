"""Check player OAR conditions, arm tracks and preserved Skyrim timing."""
import json
from math import degrees
from arm_tracks import heading, rotation, track_blocks
from squeeze import FP_JOINTS, PLAYER_ARMS, aimed, first_person_clips, first_person_sources, player_clips
from vanilla_clips import vanilla_clips


def torso_heading(raw, keys, index):
    # The spine is attached to COM, not the pelvis.
    x, y, z, w = 0, 0, 0, 1
    for joint in (4, 24, 25, 26):
        a, b, c, d = rotation(raw, keys[joint][index])
        x, y, z, w = (w*a + x*d + y*c - z*b, w*b - x*c + y*d + z*a,
                      w*c + x*b - y*a + z*d, w*d - x*a - y*b - z*c)
    return degrees(heading(x, y, z, w))


def check_motion(name, raw, source, pose, *, first_person=False):
    keys = {}
    blocks = list(track_blocks(raw, keys))
    check_aim = not first_person and aimed(name)
    if name.startswith(('mlh', 'mrh')) and check_aim:
        for index in (0, -1):
            assert abs(torso_heading(raw, keys, index)) < 12, name
    if source:
        baseline = bytearray(source)
        original = []
        old_keys = {}
        for block in track_blocks(source, old_keys):
            original.append(block)
            if check_aim:
                # Only Z may change on the torso and head, in either block.
                for joint in (24, 25, 26, 35, 36):
                    delta = blocks[len(original)-1][0][joint][1] - block[0][joint][1]
                    for at in old_keys[joint]:
                        assert raw[at+delta+4] >> 4 == 3
                        baseline[at+3:at+5] = raw[at+delta+3:at+delta+5]
        assert len(raw) == len(source) and len(blocks) == len(original)
        assert raw[:blocks[0][1]] == source[:original[0][1]]  # Includes duration and annotation tracks.
        assert raw[blocks[-1][3]:] == source[original[-1][3]:]
    for index, (parts, _, _, limit) in enumerate(blocks):
        assert len(parts) == 99
        if source:
            before, _, _, old_limit = original[index]
            assert limit == old_limit
            old_end, end = before[-1][2], parts[-1][2]
            assert raw[end:end+limit-old_end] == source[old_end:limit]
        for i, (mask, start, end, _) in enumerate(parts):
            actual = raw[mask:mask+4], raw[start:end]
            if i in pose:
                assert actual == pose[i]
            elif source:
                # Includes the free arm, hands, fingers, weapons and emitters.
                old_mask, lo, hi, _ = before[i]
                assert actual == (source[old_mask:old_mask+4], baseline[lo:hi])


def verify_player_poses(folder, arms, native, game):
    jumps = {'mt_jump.hkx'} | {f'mt_jump{phase}{side}.hkx' for phase in ('fall', 'fast', 'land')
                               for side in ('', 'left', 'right')}
    all_names = {name for hand in PLAYER_ARMS for name in player_clips(hand)}
    originals = vanilla_clips(game, all_names) if game else {}
    assert set(PLAYER_ARMS['Left']) == {27, 28, 29, 38, *range(52, 56), *range(67, 82)}
    assert set(PLAYER_ARMS['Right']) == {30, 31, 32, 39, *range(56, 60), *range(82, 97)}
    assert set(PLAYER_ARMS['Both']) == set(arms)
    paths = set()
    for index, (hand, joints) in enumerate(PLAYER_ARMS.items()):
        sub = folder/('Player' + hand)
        config = json.loads((sub/'config.json').read_text())
        assert config['requiredBehaviorProjectName'] == 'DefaultFemale'
        assert config['interruptible'] and config['replaceOnLoop'] and config['priority'] == 10000013 + index
        drawn, marker, selector = config['conditions']
        assert drawn['condition'] == 'IsWeaponDrawn' and marker['condition'] == 'IsInFaction'
        assert marker['Faction'] == {'pluginName': 'MMESprayTest.esp', 'formID': '806'}
        assert selector['condition'] == 'MMEPlayerMilk' + hand and selector['requiredPlugin'] == 'MMEExtensions'
        assert selector['condition'].encode() in native
        names = set(player_clips(hand))
        assert jumps <= names
        if hand == 'Both':
            assert names == jumps
        else:
            assert {'1hm_idle.hkx', '1hm_runforward.hkx', 'sneak1hm_idle.hkx', 'sneakmtidle.hkx',
                    'magcast_runright.hkx', 'mag_turnleft60.hkx', 'mlhmrh_aimedconcentrationloop.hkx'} <= names
            prefix, other = ('mlh_', 'mrh_') if hand == 'Left' else ('mrh_', 'mlh_')
            assert not any(name.startswith(other) or 'equip' in name for name in names)
            for action in ('idle', 'precharge', 'chargeloop', 'readyloop', 'release', 'preaimedcon', 'aimedconcentration'):
                assert prefix + action + '.hkx' in names
        pose = {i: arms[i] for i in joints}
        for name in names:
            paths.add(sub/name)
            raw = (sub/name).read_bytes()
            check_motion(name, raw, originals.get(name), pose)
            if name.startswith(('mag', 'mlh', 'mrh')):
                alias = sub/'XPMSE'/('xpe0_' + name)
                assert alias.read_bytes() == raw
                paths.add(alias)
    return paths


def verify_first_person(folder, game):
    from arm_tracks import arm_pose

    if game:
        sources, lowered = first_person_sources(game)
    else:
        sources = {}
        lowered = arm_pose((folder/'PlayerBoth/mlh_idle.hkx').read_bytes())
    assert FP_JOINTS['Left'] == (27, 28, 29, 38) and FP_JOINTS['Right'] == (30, 31, 32, 39)
    assert FP_JOINTS['Both'] == FP_JOINTS['Left'] + FP_JOINTS['Right']
    paths = set()
    for hand, joints in FP_JOINTS.items():
        pose = {i: lowered[i] for i in joints}
        groups = first_person_clips(hand)
        assert {'mlh_idle.hkx', 'mrh_idle.hkx', 'mlhmrh_aimedconcentrationloop.hkx',
                'sneak1hm_idle.hkx', 'mt_jump.hkx', 'mt_jumpland.hkx'} <= groups['Player']
        if hand == 'Both':
            assert {'dmagaimconloop.hkx', 'dmagaimrelease.hkx'} <= groups['Player']
        for side in ('Left', 'Right'):
            prefix = 'm' + side[0].lower() + 'h_'
            equipped = hand in (side, 'Both')
            for action in ('preaimedcon', 'aimedconcentration', 'precharge', 'chargeloop', 'readyloop', 'release'):
                assert (prefix + action + '.hkx' in groups['Player']) == equipped
            assert (prefix + 'equip.hkx' in groups['Draw']) == equipped
        for group, names in groups.items():
            sub = folder/(group + hand)
            config = json.loads((sub/'config.json').read_text())
            assert config['requiredBehaviorProjectName'] == 'FirstPerson'
            assert config['interruptible'] and config['replaceOnLoop']
            conditions = config['conditions']
            if group == 'Player':
                assert conditions[0]['condition'] == 'IsWeaponDrawn'
                conditions = conditions[1:]
            selector, helper = conditions
            assert helper['condition'] == 'IsInFaction' and helper['negated']
            assert helper['Faction'] == {'pluginName': 'MMESprayTest.esp', 'formID': '824'}
            assert selector['condition'] == 'MMEPlayerMilk' + hand and selector['requiredPlugin'] == 'MMEExtensions'
            for name in names:
                assert ('equip' in name) == (group == 'Draw')
                raw = (sub/name).read_bytes()
                check_motion(name, raw, sources.get(name), pose, first_person=True)
                paths.add(sub/name)
    return paths
