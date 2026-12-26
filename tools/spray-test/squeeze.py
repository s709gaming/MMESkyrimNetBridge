"""Build the local third-person Milk Spray poses from the two pinned MME idles."""
import json
from hashlib import sha256
from pathlib import Path
from struct import pack_into, unpack_from
from arm_tracks import apply_pose, arm_pose, face_forward

ROOT = Path(__file__).resolve().parents[2]
OAR = Path('Meshes/actors/character/animations/OpenAnimationReplacer/MME_MilkSpray')
# Lengths in 30 fps frames from Skyrim - Animations.bsa. Keep the natural
# breathing cycle on loops. Only one-shot wind-ups and releases need trimming.
LOOPS = ('mlh_idle', 'mrh_idle', 'dmagaimconloop', 'mlhmrh_aimedconcentrationloop',
         'mlh_aimedconcentration', 'mrh_aimedconcentration')
TRANSITIONS = {
    'mlh_preaimedcon': 11, 'mrh_preaimedcon': 11, 'dmagpreaimcon': 8,
    'dmagpreaimconcharge': 16, 'dmagaimconcharge': 75, 'dmagaimrelease': 29,
    'mlh_release': 25, 'mrh_release': 25,
}
# Offsets here apply only to these two 64-bit, single-block spline clips.
HASHES = {
    'Standing': '99728b82f207d2eea905f4e77fc11cbae0c2c83ceacc9c07f5af26b14f8bcfce',
    'Sneaking': '52b9ea67dadce1fd40c2172489ee975def4fec6d103435f213bbf66cabf0c687',
}


def pose_data(stance):
    manifest = json.loads((ROOT/'tools/fullness-idle-assets.json').read_text())
    entry = next(x for x in manifest if f'/{stance}/' in x['destination'])
    data = bytearray((ROOT/'fomod/choices/milk-fullness-idles'/entry['destination']).read_bytes())
    if sha256(data).hexdigest() != HASHES[stance]:
        raise ValueError(f'Recheck the {stance} clip before editing its timing')
    start = unpack_from('<I', data, data.index(b'__data__') + 20)[0]
    # Standing has two footstep events. Only locomotion should play those.
    # Keep the array storage and offsets intact, just expose zero events.
    pack_into('<I', data, start + 416 + 16, 0)
    return data, start + 240


def condition(name, **fields):
    return {'condition': name, 'requiredVersion': '1.0.0.0', **fields}


def steps(stance):
    # Blast uses separate wind-up and hold clips. Keep the original timings
    # and spell cues, including the longer charge while crouched.
    for hand in ('mlh', 'mrh'):
        for action in ('precharge', 'chargeloop', 'readyloop'):
            name = f'{hand}_{action}.hkx'
            yield name, 'XPMSE/xpe0_' + name
    yield 'mlh_preready.hkx', 'XPMSE/xpe0_mlh_preready.hkx'
    if stance == 'Sneaking':
        for gait, directions in [
            ('run', 'forward backward frwrdleft frwrdright bckwrdleft bckwrdright left right'),
            ('walk', 'forward bckward fwrwrdleft frwrdright bckwrdleft bckwrdright left right'),
        ]:
            for direction in directions.split():
                name = f'sneak{gait}_{direction}.hkx'
                yield name, 'abc0_' + name
        for side in ('left', 'right'):
            for angle in (60, 180):
                name = f'sneak_turn{side}{angle}.hkx'
                yield name, 'abc0_' + name
    else:
        for gait in ('walk', 'run'):
            for direction in ('forward', 'backward', 'left', 'right', 'forwardleft',
                              'forwardright', 'backwardleft', 'backwardright'):
                stem = gait + direction + '.hkx'
                src = 'nude_top_free/female/mt_' + stem
                yield 'mag_' + stem, src
                if gait == 'run' and direction in ('left', 'right'):
                    yield 'mag_runstrafe' + direction + '.hkx', src
        # Skyrim swaps to these steps during a cast. Spellings match magicbehavior.hkx.
        for gait, directions in [
            ('magcast_run', 'forward backward left right forwardleft frwrdright backwrdleft bckwrdright strafeleft straferight'),
            ('magcast_walk', 'forward backward left right forwrdleft frwrdright bckwrdleft bckwrdrht'),
            ('mag_turn', 'left60 right60 left180 right180'),
            ('magcast_turn', 'left60 right60 left180 right180'),
            ('magic_sprint', 'forward'),
        ]:
            for direction in directions.split():
                name = gait + direction + '.hkx'
                yield name, 'XPMSE/xpe0_' + name


# These are build inputs only. The Modesty sneak set turns around on retreat,
# so use forward-facing steps for the drawn spell.
GAITS = {
    'Standing': 'e4e8fd63154df14a39fe02e6733844b22838bd2f4edfaa0af7581962d9389193',
    'Sneaking': '9aae6d602e02fd68d4f272fcfcbb3e209800f3b79b7ed09135e33d53b0e0c82e',
}


def movement_files(mods, stance):
    animations = Path('meshes/actors/character/animations')
    if stance == 'Standing':
        base = mods/'Dynamic Feminine Female Modesty Animations OAR'/animations/'OpenAnimationReplacer/KP_nudePC'
    else:
        base = mods/'Devious Devices [SE][AE][VR] 5.2.7z'/animations/'DD'
    magic = mods/'XP32 Maximum Skeleton Special Extended'/animations
    files = {src: ((magic if src.startswith('XPMSE/') else base)/src).read_bytes()
             for _, src in steps(stance)}
    if sha256(b''.join(files[k] for k in sorted(files))).hexdigest() != GAITS[stance]:
        raise ValueError(f'Recheck the {stance} movement sources before changing tracks')
    return files


def build_poses(out, motion):
    folder = out/OAR
    folder.mkdir(parents=True, exist_ok=True)
    (folder/'config.json').write_text(json.dumps({
        'name': 'MME Milk Spray',
        'description': 'Hold the squeeze while Milk Spray or Milk Blast is drawn. Lower hands by sheathing.'
    }, indent=2))
    arms = arm_pose(pose_data('Standing')[0])
    # Scripted casts don't enter Skyrim's player casting graph. Give the
    # helper a stationary clip, scoped to the equipped spray marker.
    helper = folder/'Helper'
    helper.mkdir(exist_ok=True)
    (helper/'config.json').write_text(json.dumps({
        'name': 'Milk Spray Helper',
        'priority': 10000012,
        'interruptible': True, 'replaceOnLoop': True,
        'hasCustomBlendTimeOnInterrupt': True, 'blendTimeOnInterrupt': 0.1,
        'conditions': [condition('IsInFaction', Faction={'pluginName': 'MMESprayTest.esp', 'formID': '824'})]
    }, indent=2))
    # NPCs can resume their standing idle while the aimed spell is still running.
    for name in ('staticposeb.hkx', 'female/mt_idle.hkx', 'male/mt_idle.hkx'):
        (helper/name).parent.mkdir(exist_ok=True)
        (helper/name).write_bytes(pose_data('Standing')[0])
    for index, stance in enumerate(HASHES):
        sub = folder/stance
        (sub/'XPMSE').mkdir(parents=True, exist_ok=True)
        # The existing equipment hook marks only casters with a working chest anchor.
        config = {
            'name': 'Milk Spray ' + stance,
            'priority': 10000010 + index,
            'requiredBehaviorProjectName': 'DefaultFemale',
            'interruptible': True, 'replaceOnLoop': True,
            'hasCustomBlendTimeOnInterrupt': True, 'blendTimeOnInterrupt': 0.16,
            'conditions': [
                condition('IsWeaponDrawn'),
                # Only the controller grants this marker, after both hands match.
                condition('IsInFaction', Faction={'pluginName': 'MMESprayTest.esp', 'formID': '806'}),
                condition('IsSneaking', negated=stance == 'Standing'),
            ]
        }
        (sub/'config.json').write_text(json.dumps(config, indent=2))
        data, anim = pose_data(stance)
        if stance == 'Sneaking':
            data = apply_pose(data, arms)
            (sub/'sneak1hm_idle.hkx').write_bytes(data)
            (sub/'sneakmtidle.hkx').write_bytes(data)
        else:
            data = face_forward(data)
        # Change only the arms on movement and Blast charge clips.
        files = movement_files(motion, stance)
        for name, src in steps(stance):
            walking = apply_pose(files[src], arms)
            (sub/name).write_bytes(walking)
            if stance == 'Standing' or src.startswith('XPMSE/'):
                (sub/'XPMSE'/('xpe0_' + name)).write_bytes(walking)
        for name in (*LOOPS, *TRANSITIONS):
            clip = data.copy()
            if name in TRANSITIONS:
                # Play just the opening frames, never speed up the whole idle.
                frames = TRANSITIONS[name]
                pack_into('<f', clip, anim + 20, frames / 30)
                pack_into('<I', clip, anim + 56, frames + 1)
            (sub/f'{name}.hkx').write_bytes(clip)
            (sub/'XPMSE'/f'xpe0_{name}.hkx').write_bytes(clip)
