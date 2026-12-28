"""Inspect the selected Milk Magic layer, including all record owners and animation paths."""
from pathlib import Path
from struct import unpack_from
import sys
import re

root = Path(sys.argv[1])
release = '--native' in sys.argv
native = Path(sys.argv[sys.argv.index('--native')+1]) if release else root/'SKSE/Plugins/MMEExtensions.dll'
native_bytes = native.read_bytes()
data = (root/'MMESprayTest.esp').read_bytes()
offset = 0
records = {}
magic_records = {}
groups = 0
while offset < len(data):
    kind, size, flags, form, _, version = unpack_from('<4s5I', data, offset)
    if kind == b'GRUP':
        assert offset + size <= len(data)
        groups += 1
        offset += 24
        continue
    assert version == 44 and flags == 0 and form not in records
    if kind in (b'MGEF', b'SPEL'):
        magic_records[form-0x1000800] = data[offset+24:offset+24+size]
    if form in (0x1000827, 0x1000828, 0x1000829, 0x100082a):
        body = data[offset+24:offset+24+size]
        assert b'FULL\x09\x00Milk Jet\x00' in body
        if kind == b'SPEL':
            assert b'high-pressure burst of milk' in body
            assert b'MMESpraySpell'+str(form-0x1000800).encode()+b'\0' in body
    records[form] = kind
    offset += 24 + size
assert offset == len(data)
assert records.pop(0) == b'TES4'
record_count = len(records)
assert len(records) + groups == unpack_from('<I', data, 34)[0]
import wave
from struct import pack
for keyword in (0x1000833,0x1000834,0x1000835):
    assert records.pop(keyword) == b'KYWD'
assert records.pop(0x100084d) == b'MGEF'
assert records.pop(0x100084e) == b'SPEL'
assert records.pop(0x1000840) == b'QUST'
assert records.pop(0x1000841) == b'FLST'
from mage_package import packages
for key, body in packages():
    assert records.pop(key) == b'PACK' and body in data
    assert b'LNAM'+pack('<H',4)+pack('<I',key) in data
assert records.pop(0x100082c) == b'CSTY'
assert unpack_from('<6f',data,data.index(b'CSGD')+18) == (0,10,0,0,0,0)
for i in range(8):
    assert records.pop(0x1000810+i)==b'SOUN'
    assert records.pop(0x1000818+i)==b'SNDR'
    assert data.count(b'SDSC\x04\x00'+pack('<I',0x1000818+i))==1
    name='MaMi_'+('Spray' if i < 4 else 'Jet')+str(i%4+1)+'_LPM.wav'
    wav=root/'Sound/fx/MMESpray'/name
    assert data.count(name.encode())==1 and b'smpl' in wav.read_bytes()
    with wave.open(str(wav)) as stream:
        assert stream.getnframes() > stream.getframerate()
assert data.count(b'LNAM\x04\x00\x01\x10\x00\x01')==8
hit=data.index(b'DATA',data.index(b'MMESpraySpray\0'))+6
assert unpack_from('<I',data,hit+12)[0]==22
for i in (7,8,10,11,12,13):
    assert records.pop(0x1000800+i)==b'PROJ'
assert records.pop(0x1000820) == b'MGEF'
assert records.pop(0x1000821) == b'SPEL'
assert records.pop(0x1000825) == b'MGEF'
assert records.pop(0x1000826) == b'SPEL'
assert records.pop(0x1000842) == b'MGEF' and records.pop(0x1000843) == b'SPEL'
assert records.pop(0x1000844) == b'FLST'
fear = data.index(b'DATA',data.index(b'MMESprayFear\0'))+6
assert unpack_from('<7I',data,fear+64)==(7,1,0,0,1,3,0xffffffff)
assert unpack_from('<I',data,fear)[0] & 0x1013 == 0x1013  # hostile, recover, no hit event
assert data.count(b'EFID\x04\x00'+pack('<I',0x1000842)+b'EFIT\x0c\x00'+pack('<fII',100,0,5))==1
assert unpack_from('<I',data,fear+32)[0] == 0x7D450
assert records.pop(0x100084f) == b'FLST'
assert records.pop(0x1000854) == b'EFSH'
glow = data.split(b'MMEMilkHealFXS\0',1)[1].split(b'DATA\x38\x01',1)[1][:312]
for at in (16,56,188,192,196):
    rgb = glow[at:at+3]
    assert max(rgb)-min(rgb) <= 1
assert glow[56] >= 240 and glow[192] >= 240
for i,sound in enumerate((0x3E958,0x3F361)):
    assert records.pop(0x1000850+i) == b'RFCT' and records.pop(0x1000852+i) == b'SOUN'
    assert b'MMEHeal'+(b'Stream',b'Burst')[i]+b'FX\0DATA\x0c\x00'+pack('<III',0,0x1000854,0) in data and b'SDSC\x04\x00'+pack('<I',sound) in data
bosses, chiefs = data.split(b'MMESprayBosses\0',1)[1].split(b'MMESprayChiefs\0')
assert b'LNAM\x04\x00'+pack('<I',0x3df09) not in bosses
assert b'LNAM\x04\x00'+pack('<I',0x1c902) in bosses  # Lost Knife boss
assert b'LNAM\x04\x00'+pack('<I',0x3df09) in chiefs  # Bandit Chief
assert b'LNAM\x04\x00'+pack('<I',0x1bcd8) not in bosses  # ordinary bandit
stun = data.index(b'DATA',data.index(b'MMESprayStagger\0'))+6
assert unpack_from('<7I',data,stun+64)==(33,0xffffffff,0,0,1,3,0xffffffff)
assert data.count(b'EFID\x04\x00'+pack('<I',0x1000825))==1
assert records.pop(0x1000824) == b'FACT'
assert records.pop(0x1000822) == b'SPEL'
assert records.pop(0x1000836) == b'SPEL'
assert records.pop(0x1000823) == b'MGEF'
assert b'VMAD' not in data.split(b'MMESprayAid\0')[1].split(b'DATA')[0]
assert data.count(b'EFID\x04\x00'+pack('<I',0x1000823)) == 1
show = data.split(b'MMESpraySpell54\0')[1].split(b'EFIT')[0]
assert b'Milk Show\0' in show and b'ETYP' not in show and b'EFID\x04\x00'+pack('<I',0x1000845) in show
assert records.pop(0x1000845) == b'MGEF'
for index,percent in enumerate(range(50,201,25)):
    assert records.pop(0x1000846+index) == b'PROJ'
    off = data.index(b'DATA',data.index(f'MMEShowJet{percent}\0'.encode()))+6
    assert unpack_from('<f',data,off+12)[0] == 1
npc_hit=data.index(b'DATA',data.index(b'MMESprayCompanion\0'))+6
assert unpack_from('<I',data,npc_hit+12)[0] == 20
assert data.count(b'EFID\x04\x00'+pack('<I',0x1000820))==1
for i,kind in enumerate([b'MGEF',b'SPEL',b'MGEF',b'SPEL',b'PROJ'],39):
    assert records.pop(0x1000800+i)==kind
for name,school in [(b'MMESprayLance',22),(b'MMESprayLanceAttack',20)]:
    offset=data.index(b'DATA',data.index(name+b'\0'))+6
    assert unpack_from('<I',data,offset+12)[0]==school
    assert unpack_from('<I',data,offset+72)[0]==0x100082b
    assert unpack_from('<II',data,offset+80)==(1,2)
offset=data.index(b'DATA',data.index(b'MMELanceJet\0'))+6
assert unpack_from('<HHfff',data,offset)==(0,1,0,2500,6400)
assert unpack_from('<ff',data,offset+76)==(0,.25)  # lifetime and relaunch interval
assert unpack_from('<f',data,offset+52)[0]==0  # no impact force
assert data.count(b'MMELance.nif\0') == 1
burst = (root/'Meshes/MaMi/MMELance.nif').read_bytes()
art = Path(__file__).with_name('blast')
assert burst == (art/'MMELance.nif').read_bytes()
assert all(name in burst for name in (b'MME Blast L', b'MME Blast R', rb'textures\MMEExtensions\MilkJetMist.dds'))
texture = (root/'Textures/MMEExtensions/MilkJetMist.dds').read_bytes()
assert texture == (art/'MilkJetMist.dds').read_bytes() and texture.startswith(b'DDS ')
assert unpack_from('<II',texture,12)==(512,512) and len(texture)==1398228
regular = (root/'Meshes/MaMi/MaMi_MilkStreamProjectile_01.nif').read_bytes()
normalSpeed = pack('<ff',2000,1404)
assert regular.count(normalSpeed) == 2
assert records == {0x1000800+i: kind for i, kind in enumerate(
    [b'PROJ', b'MGEF', None, b'MGEF', b'SPEL', b'SPEL', b'FACT']) if kind}
scripts = {'MMEPatronOptions','MMEMageAliases','MMESprayRoster','MMESprayLab','MMESprayAssist','MMEMaidRosterUI','MMEAlertsMCM','MMEAlertsController','MMEAlertsSkyrimNet','MMESpraySettings','MMEExtensionsNative','MMESprayWardrobe','MMESprayControl','MMESprayHit','MMEMilkLanceHit','MMESprayTests','MMENarrationDefaults','MMEChestCurseNarration','MMESprayNotices','MMESprayReserve'}
if release:
    scripts -= {'MMESprayLab', 'MMESprayTests'}
    assert set(root.rglob('*.psc')) == {root/'Source/Scripts'/(n+'.psc') for n in scripts}
    assert not list(root.rglob('*.dll'))
    assert not any('CP_Elsie' in str(path) for path in root.rglob('*'))
    assert b'MME Extensions\0' in data and b'MME local QA' not in data
    # Magelight is optional. The MCM may query the installed plugin version
    # and show help. Only the roster UI can call the external API.
    for name in scripts - {'MMEMaidRosterUI'}:
        text = (root/'Source/Scripts'/(name+'.psc')).read_text(encoding='utf-8-sig')
        calls = '\n'.join(line.split(';', 1)[0] for line in text.splitlines())
        assert not re.search(r'(?i)\bMagelight\s*\.\s*\w+\s*\(', calls), name
        assert b'mmemaidrosterui' not in (root/'Scripts'/(name+'.pex')).read_bytes().lower(), name
    assert sorted(f.name for f in (root/'Textures').rglob('*.dds')) == ['FluidA.dds','MilkJetMist.dds']
    for item in root.rglob('*'):
        if item.is_file() and item.suffix.lower() in ('.psc', '.pex', '.esp', '.html', '.json', '.yaml', '.prompt'):
            raw = item.read_bytes()
            assert not any(word in raw for word in (b'MMESprayLab', b'MMESprayTests', b'MME local QA')), item
assert set(root.rglob('*.pex')) == {root/'Scripts'/(n+'.pex') for n in scripts}
assert (root/'Textures/MaMi/FluidA.dds').exists()
assert (root/'Meshes/MaMi/MaMi_MilkStreamProjectile_01.nif').exists()
clips = list(root.rglob('*.hkx'))
assert clips and all(p.read_bytes()[16] == 8 for p in clips)
print(f'{record_count} new records, no overrides, {len(clips)} 64-bit clips')
# The listed base is for the spell menu. Only the hit code can change Health.
for idx, effect, equip, magnitude in [(4,1,0x13f44,8),(33,32,0x13f45,4),(40,39,0x13f44,20),
                                     (42,41,0x13f44,10),(34,35,None,8)]:
    record, visual = magic_records[idx], magic_records[effect]
    if equip:
        assert b'ETYP\x04\x00'+pack('<I',equip) in record
    assert record.count(b'EFID') == record.count(b'EFIT') == 1
    assert b'EFID\x04\x00'+pack('<I',0x1000800+effect)+b'EFIT\x0c\x00'+pack('<fII',magnitude,0,0) in record
    assert b'KWDA' not in record and b'KWDA' not in visual
    field = visual.index(b'DATA\x98\x00') + 6
    assert unpack_from('<I',visual,field+16)[0] == 0xffffffff  # No resistance modifier.
    assert unpack_from('<II',visual,field+64) == (1,0xffffffff)  # Script with no primary actor value.
    assert unpack_from('<I',visual,field+88)[0] == 0xffffffff
assert b'MMESprayHit' not in data and data.count(b'MMEMilkLanceHit') == 2 and data.count(b'VMAD') == 3
assert data.count(b'EFID\x04\x00' + (0x1000801).to_bytes(4, 'little')) == 1
# Keep ordinary movement outside the drawn spell. First person also covers spell draw and sheathe.
import json
from squeeze import FP_OAR, LOOPS, TRANSITIONS, OAR, pose_data, steps, movement_files
from arm_tracks import apply_pose, arm_pose, tracks
from verify_player_poses import verify_first_person, verify_player_poses

arms = arm_pose(pose_data('Standing')[0])

assert set(LOOPS) == {'mlh_idle', 'mrh_idle', 'mlh_aimedconcentration',
                      'mrh_aimedconcentration', 'dmagaimconloop', 'mlhmrh_aimedconcentrationloop'}
assert set(TRANSITIONS) == {'mlh_preaimedcon', 'mrh_preaimedcon', 'mlh_release', 'mrh_release',
                            'dmagaimconcharge', 'dmagpreaimcon', 'dmagpreaimconcharge', 'dmagaimrelease'}
helper = root/OAR/'Helper'
assert json.loads((helper/'config.json').read_text())['conditions'][0]['Faction']['formID'] == '824'
expected = {helper/name for name in ('staticposeb.hkx','female/mt_idle.hkx','male/mt_idle.hkx')}
assert all(file.read_bytes() == pose_data('Standing')[0] for file in expected)
game = Path(sys.argv[sys.argv.index('--game')+1]) if '--game' in sys.argv else None
expected.update(verify_player_poses(root/OAR, arms, native_bytes, game))
expected.update(verify_first_person(root/FP_OAR, game))
for stance, seconds in [('Standing', 6.5), ('Sneaking', 4.0)]:
    sub = root/OAR/stance
    config = json.loads((sub/'config.json').read_text())
    assert config['requiredBehaviorProjectName'] == 'DefaultFemale' and config['interruptible']
    rules = {rule['condition']: rule for rule in config['conditions']}
    assert 'IsActorBase' not in rules and 'IsWeaponDrawn' in rules
    assert rules['IsInFaction']['Faction'] == {'pluginName': 'MMESprayTest.esp', 'formID': '806'}
    assert rules['IsSneaking']['negated'] == (stance == 'Standing')
    npc, paired = rules['OR']['Conditions']
    assert npc['condition'] == 'IsActorBase' and npc['negated']
    assert npc['Actor base'] == {'pluginName': 'Skyrim.esm', 'formID': '7'}
    assert paired['condition'] == 'MMEPlayerMilkBoth' and paired['requiredPlugin'] == 'MMEExtensions'
    source, anim = pose_data(stance)
    if stance == 'Sneaking':
        source = apply_pose(source, arms)
        for idle in ('sneak1hm_idle.hkx', 'sneakmtidle.hkx'):
            expected.add(sub/idle)
            assert (sub/idle).read_bytes() == source
    else:
        # Check the installed loop independently of the pose generator.
        loop = (sub/'dmagaimconloop.hkx').read_bytes()
        rotations = {}
        tracks(source, rotations)
        for joint in (24, 25, 26):
            keys = rotations[joint]
            assert loop[keys[0]:keys[0]+5] == loop[keys[-1]:keys[-1]+5]
            for at in keys:
                packed = unpack_from('<H', loop, at+3)[0]
                # Positive W and under half a degree of counterturn per joint.
                assert packed >> 12 == 3 and 2035 <= (packed & 0xfff) < 2047
                source[at+3:at+5] = loop[at+3:at+5]
    walking = dict(steps(stance))
    assert len(walking) == (52 if stance == 'Standing' else 27)
    for hand in ('mlh','mrh'):
        assert all(f'{hand}_{action}.hkx' in walking for action in ('precharge','chargeloop','readyloop'))
    assert 'mlh_preready.hkx' in walking
    if stance == 'Standing':
        assert sum(name.startswith('magcast_') for name in walking) == 22
        assert 'magic_sprintforward.hkx' in walking and 'mag_turnright180.hkx' in walking
    originals = movement_files(Path(sys.argv[2]), stance) if len(sys.argv) > 2 else None
    for name in walking:
        path = sub/name
        expected.add(path)
        raw = path.read_bytes()
        parts, _, _ = tracks(raw)
        if originals:
            original = originals[walking[name]]
            before, _, _ = tracks(original)
            assert len(raw) == len(original) and len(parts) == len(before)
        for i, (mask, begin, end, _) in enumerate(parts):
            if i in arms:
                assert (raw[mask:mask+4], raw[begin:end]) == arms[i]
            elif originals:
                # Legs, spine, head, camera and magic emitters keep their own motion.
                old_mask, lo, hi, _ = before[i]
                assert raw[mask:mask+4] == original[old_mask:old_mask+4]
                assert raw[begin:end] == original[lo:hi]
        if stance == 'Standing' or walking[name].startswith('XPMSE/'):
            alt = sub/'XPMSE'/('xpe0_' + name)
            expected.add(alt)
            assert alt.read_bytes() == raw
    for name in (*LOOPS, *TRANSITIONS):
        normal, alternate = sub/f'{name}.hkx', sub/'XPMSE'/f'xpe0_{name}.hkx'
        expected.update((normal, alternate))
        clip = normal.read_bytes()
        assert clip == alternate.read_bytes()
        assert len(clip) == len(source) and clip[anim+60:] == source[anim+60:]
        assert unpack_from('<I', clip, anim+192)[0] == 0  # No footstep cues.
        frames = TRANSITIONS.get(name, int(seconds * 30))
        assert abs(unpack_from('<f', clip, anim+20)[0] - frames/30) < 0.00001
        assert unpack_from('<II', clip, anim+56) == (frames+1, 1)
from elsie_poses import MANIFEST, animation_files
if (root/MANIFEST).is_file():
    expected.update(root/file for file in animation_files(root))
    assert not (root/'CP_Elsie.esp').exists() and b'CP_Elsie.esp' not in data
assert set(clips) == expected, "Extra animations found. Rebuild into a clean test output."
print('Verified drawn spell, both poses, transitions and walking arm tracks')
mesh = (root/'Meshes/MaMi/MaMi_MilkStreamProjectile_01.nif').read_bytes()
assert mesh.count(b'textures\\effects\\BloodStreams01.dds') == 2
assert mesh.count(b'textures\\effects\\FluidDrops02.dds') == 0
assert b"pStringyVomit" not in mesh

# Each range must pair its own collision distance with both matching emitters.
for percent in range(50,201,25):
    name = 'MaMi_MilkStreamProjectile_01' if percent == 100 else f'MMESpray{percent}'
    path = root/'Meshes/MaMi'/f'{name}.nif'
    offset = data.index(path.name.encode()+b'\0')
    start = data.index(b'DATA',offset)+6
    assert abs(unpack_from('<f', data, start+12)[0]-768*percent/100)<0.001
    from struct import pack
    assert path.read_bytes().count(pack('<ff',20*percent,14.04*percent))==2
gen = root/'Source/Scripts' if release else root.parent/'source'
if not release and not (gen/'MMEAlertsMCM.psc').is_file():
    gen = Path(__file__).resolve().parents[2]/'build/spray/source'
page = (gen/'MMEAlertsMCM.psc').read_text()
settings = (gen/'MMESpraySettings.psc').read_text()
assert 'Pages[5] = MMELocalization.Text("Milk Magic")' in page
assert page.count('si = sprayIDs.Find(option)')==5
assert page.count(' = AddToggleOption(MMELocalization.Text("Friendly Stagger")')==1
assert 'MMESpraySettings.Reach(' not in page
assert 'Reach(amount)' in settings and 'Reach(Read(1))' in settings
for i in range(92):
    if i==2: continue
    assert page.count(f'sprayIDs[{i}] =')==1
    assert settings.count(f'If i == {i}\n') >= 6
assert 'Pages[12] = MMELocalization.Text("Troubleshoot ")' in page
for i in (33,39,49,73,82):
    assert f'MMESpraySettings.Read({i}) * 0.1' in page or (f'choice{i} = MMESpraySettings.Read({i})' in page and f'choice{i} * 0.1' in page)
assert 'value *= 10.0' in page and 'SetSliderDialogInterval(0.1)' in page
for i in (74,76,78,80):
    assert f'sprayIDs[{i}] = AddSliderOption(MMELocalization.Text("Power per Character Level"), MMESpraySettings.Read({i}) * 0.01, "{{2}}")' in page
    assert f'sprayIDs[{i+1}] = AddSliderOption(MMELocalization.Text("Milk Maid Level Bonus"), MMESpraySettings.Read({i+1}) * 0.1, "{{1}}%")' in page
assert 'SetSliderDialogRange(0.0,2.0)' in page and 'SetSliderDialogInterval(0.05)' in page
assert 'value *= 100.0' in page and 'SetSliderDialogInterval(0.5)' in page
assert 'ChangeMilkSetting(si, MMESpraySettings.ResetValue(si))' in page
assert 'ChangeMilkSetting(si, Math.Floor(value + 0.5))' in page
refresh = page.split('Function ChangeMilkSetting(')[1].split('EndFunction')[0]
assert 'Float[] preview = MMESpraySettings.Preview(Game.GetPlayer())' in refresh
assert not re.search(r'(?i)Float\[\]\s+\w+\s*=\s*None\b', refresh)
assert 'If !sprayPage || CurrentPage != Pages[5]' in refresh
assert refresh.count('SetSliderOptionValue(sprayIDs[si]') == 3
for i in range(4):
    assert f'SetTextOptionValueST(MilkEstimate(preview[{i}]),true,"MilkEstimate{i}")' in refresh
for binding in (b'MilkSpellPower', b'TakeSpraySeconds', b'TakeSprayHands', b'ProbeSprayHand', b'StopMilkHand',
                b'PlayerMilkHit', b'StartMilkReaction', b'ClaimMilkPush', b'MMESpray_Reaction',
                b'ListenSprayFrames', b'NextSprayFrame', b'TakeSprayHit', b'CancelSprayFrame',
                b'MMESpray_PlayerFlow', b'NextMilkBlast', b'MilkBlastHand', b'MilkBlastPartner', b'MMESpray_PlayerBurst'):
    assert binding in native_bytes, binding
assert b'FireMilkLance' in native_bytes
assert b'SprayHands' in native_bytes
for export in (b'AimMilkAttack',b'MilkAttackResult',b'ProbeMilkHit',b'MilkHitReady',b'TakeMilkHit'):
    assert export in native_bytes
assert 'sprayArmorMenu = AddMenuOption(' in page and page.count('option == sprayArmorMenu') == 4
assert 'SetMenuDialogOptions(MilkArmorLabels())' in page and 'SetMenuDialogStartIndex(MMESpraySettings.ArmorMode())' in page
assert 'MMESpraySettings.SetArmorMode(index)' in page and 'MMESpraySettings.SetArmorMode(0)' in page
assert 'StorageUtil.SetIntValue(None,"MMESpray.Strip",mode)' in settings and 'MMESprayWardrobe.Refresh()' in settings
assert 'If name == "armor"' in settings and 'Return keys + "ammo armor"' in settings
assert 'StorageUtil.GetIntValue(None,"MMESpray.Strip",0)' in settings
assert 'sprayIDs[89] = AddMenuOption(' in page and page.count('option == sprayIDs[89]') == 2
assert 'SetMenuDialogOptions(MilkAmmoLabels())' in page and 'SetMenuDialogDefaultIndex(MMESpraySettings.Initial(89))' in page
assert 'MMESpraySettings.Write(89,index)' in page
for i,label in enumerate(('Conservative','Progressive','Ammo Only','Budget Only','Unlimited')):
    assert f'labels[{i}] = MMELocalization.Text("{label}")' in page
for i,condition in ((56,'choice89 == 3 || choice89 == 4'),(90,'choice89 == 2 || choice89 == 4')):
    slider = page.split(f'sprayIDs[{i}] = AddSliderOption(')[1].splitlines()[0]
    assert condition in slider and 'OPTION_FLAG_DISABLED' in slider
assert 'choice90 == 0 && choice89 < 2' in page and 'choice90 == 0 && choice89 == 3' in page
assert 'If Read(27) != Initial(27)' in settings and 'If !StorageUtil.HasIntValue(p,settingKey)' in settings
assert page.index('Text("Milk Jet - NPCs")') < page.index('sprayIDs[91] = AddSliderOption(') < page.index('sprayIDs[88] = AddSliderOption(')
assert 'MMESpraySettings.Read(91) * 0.25, MMELocalization.Text("{2} seconds")' in page
assert 'SetSliderDialogRange(0.25,2.0)' in page and 'SetSliderDialogInterval(0.25)' in page
assert 'SetSliderDialogDefaultValue(MMESpraySettings.Initial(si) * 0.25)' in page
assert 'Quarter-seconds (2 = 0.50 seconds)' in settings
print('Verified seven paired range variants, 92 settings, Body Armor, Ammo Mode, Shot Interval and page routing')

# Enrich existing turns independently of the opt-in forced reply.
cue = Path(__file__).with_name('0790_mme_spray.prompt')
installed = root/'SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/prompts/submodules/user_final_instructions'/cue.name
assert installed.read_bytes() == cue.read_bytes()
recent = installed.parents[2]/'components/context/component_recent_events.prompt'
assert recent.read_bytes() == cue.with_name(recent.name).read_bytes()
assert 'format_event(' in recent.read_text() and 'spell_cast' in recent.read_text()
context = cue.read_text()
assert context.count('{% if ') == context.count('{% endif %}')
assert 'triggeringEvent.type == "spell_cast"' in context
assert 'spell_editor_id == "MMESpraySpell4"' in context and b'MMESpraySpell4\0' in data
assert 'is_hostile_to_actor' not in context and 'MME.Spray.Blocked' in context
assert 'MME.Spray.Cast", 0) == spray' in context and 'MME.Spray.Active' in context
assert 'npc.UUID == source_id' in context and 'npc.UUID == subject' in context
cast, hit = context.split('{% set subject = triggeringEvent.targetActor %}')
assert 'recipient' not in cast and 'MME.Spray.Result' not in cast
assert 'Enjoy the absurdity of your own dairy talents.' in hit
assert 'React with amusement to the spectacle unfolding before you.' in hit
assert context.count('Find a fresh way to make someone chuckle') == 1
assert 'get_scene_context' not in context
assert 'source_id = triggeringEvent.originatingActor' in context and ' with Milk Spray (' in context
assert ' with Milk Jet (' in context and 'Milk Lance' not in context
bridge=Path(__file__).with_name('outcome.inc').read_text()
assert 'Int hands = 0' in bridge and '(kind == 0 || kind == 1) && caster == Game.GetPlayer()' in bridge
for part in ('her left breast', 'her right breast', 'A jet of milk', 'Twin high-pressure bursts of milk'):
    assert part in bridge and part in context
assert 'squeezes out a steady stream of breast milk' in hit and 'squeezes out a high-pressure burst of breast milk' in hit
for spell in ('4', '40'):
    motion = recent.read_text().split(f'ability == "MMESpraySpell{spell}"')[1].split('{% else')[0]
    assert 'squeezed out' in motion and 'both breasts' not in motion
for code, detail in [(1,'playful splash'), (2,'wounds mid-battle.'), (3,' blast '), (4,"'s wounds."), (5,'back from the brink of death.')]:
    assert f'outcome == {code}' in hit and f'resultCode == {code}' in bridge
    assert detail in hit and detail in bridge
assert bridge.count('DirectNarration(')==1 and bridge.count('RegisterShortLivedEvent(')==1
assert 'If speak && resultCode >= 1 && resultCode <= 7' in bridge
assert 'If resultCode < 7 && reaction != ""' in bridge, 'Keep HUD jokes out of fear and fall narration'
assert 'slipped on breast milk sprayed by ' in bridge and 'A high-pressure jet of breast milk from ' in bridge
assert 'outcome != 8' in hit
assert all('A high-pressure burst of milk' in s and 'fired Milk Jet at' not in s for s in (bridge,context))
for outcome in (2,4,5):
    assert f'ElseIf resultCode == {outcome}\n        lifetime = 30000' in bridge
assert bridge.count('lifetime = 30000') == 3
assert 'DirectNarration(fact, recipient, caster)' in bridge and 'fact, fact, lifetime, caster, recipient' in bridge
assert 'subject = triggeringEvent.originatingActor' in hit and 'source_id = triggeringEvent.targetActor' in hit
assert 'Twin jets of milk' in bridge and 'Twin jets of milk' in context
assert ' blasts ' in hit and ' blasts ' in bridge
assert 'and lance' in hit and 'absurd power of a single burst of milk' in hit and 'pain and indignity' in hit
assert 'chuckle' not in bridge and 'Respond to' not in bridge and 'React to' not in bridge
compiled_bridge = (root/'Scripts/MMEAlertsSkyrimNet.pex').read_bytes()
assert all(cue in compiled_bridge for cue in (b'back from the brink of death.', b'her left breast', b'her right breast'))
print('Verified optional cast, outcome and witness prompt guards')

# Guard the local overlay against an old DLL, a hard Milk FX dependency or extra timers.
assert b'PlaceSprayPuddle' in native_bytes
assert not (root/'SKSE/Plugins/MilkFX.dll').exists()
assert not (root/'Textures/MilkFX').exists()
mesh = (root/'Meshes/MMEExtensions/SprayFX.nif').read_bytes()
assert rb'textures\milkfx\puddle.dds' in mesh.lower()
# The four corners must span one complete Milk FX puddle, with no hard cut at the center.
assert mesh.count(pack('<4f', 1, .95, .9, .35)) == 1
for x in (-15, 15):
    for y in (-15, 15):
        vertex = mesh.index(pack('<3f', x, y, 0))
        u, v = unpack_from('<ee', mesh, vertex + 16)
        assert (u < .01 if x < 0 else u > .99) and (v < .01 if y > 0 else v > .99)
assert b'decalpuddles.dds' not in mesh.lower()
control = Path(__file__).with_name('MMESprayControl.psc').read_text()
assert control.index('If !PrepareBody()') < control.index('SpendNPC(0.1)')
assert control.count('RegisterForSingleUpdate(') == 5 and 'If sillyFight && !switching && !pending' in control
options = (gen/'MMEPatronOptions.psc').read_text()
assert 'stream.Perform(patron,ticket)' in options and 'stream.AbortShow(ticket)' in options
start_show = options.split('Bool Function StartSplash(',1)[1].split('EndFunction')[0]
assert 'maid == playerRef' not in start_show and 'patron == playerRef' in start_show
perform = control.split('Bool Function Perform(',1)[1].split('EndFunction')[0]
assert '(!paidShow && owner == Game.GetPlayer())' in control
assert perform.index('If !CanDirect(true)') < perform.index('ordering = true') < perform.index('If pending') < perform.index('UnregisterForUpdate()') < perform.index('showTicket = ticket')
assert '|| pending ||' not in perform
assert 'If !performance || owner != Game.GetPlayer()' in control
hold = control.split('Bool Function DirectedHold()',1)[1].split('EndFunction')[0]
assert 'Return holding && PO3_SKSEFunctions.GetActorState(owner) == 0' in hold
assert 'ControlsEnabled()' not in hold and 'Return PO3_SKSEFunctions.GetActorState(owner) == 6' in hold
assert 'dx*dx + dy*dy > 1024.0' in control and 'showX = owner.GetPositionX()' in control
assert 'holding && moved && ReadyForShow(patron) && DirectedHold()' in control
assert 'If !hasTraining' in start_show and 'If !hasSpray' in start_show
encounter = (Path(__file__).resolve().parents[2]/'Source/Scripts/MMEPatronEncounterController.psc').read_text()
route = encounter.split('Bool Function BeginShow()',1)[1].split('EndFunction')[0]
assert '!PlayerSource' not in route and 'MMEPatronOptions.SelectSplash(available, chance, roll)' in route
assert route.index('MMEActorPreparation.Handoff') < route.index('If selected') < route.index('MMEPatronOptions.StartSplash') < route.index('If chance >= 100') < route.index('Return BeginSelfShow()')
assert 'BeginSelfShow()' not in encounter.split('String Function ShowState()',1)[1].split('EndFunction')[0]
assert 'ReleasePlayerMovement()' in encounter.split('Function StopWatching()',1)[1].split('EndFunction')[0]
assert 'If ShowFightingHeld' in encounter.split('Function ReleasePlayerMovement()',1)[1].split('EndFunction')[0]
assert 'MMEAnimationSafety.TryAcquire(maid,owner)' in options and 'MMEAnimationSafety.Release(maid,owner)' in options
assert 'MMEExtensionsNative.PatronPairFacts(owner,patron) != 1' in control
voice_cast = control.split('Bool Function RequestCast(',1)[1].split('EndFunction',1)[0]
assert voice_cast.index('If kindCode == 4') < voice_cast.index('PatronReserved(owner)') < voice_cast.index('StartStream(')
assert 'lastShowCustomer == target.GetFormID()' in voice_cast and 'MilkLeakTime() < showReplyUntil' in voice_cast
assert 'showReplyUntil = stoppedAt + 45.0' in control
assert 'MMEAnimationSafety.GetResetBlockReason(owner,' in control
assert b'MMESpray.Shows' in (root/'Scripts/MMEPatronOptions.pex').read_bytes()
native = (Path(__file__).resolve().parents[2]/'src/MilkSpray.cpp').read_text()
assert 'LookupForm<RE::SpellItem>(0x836,"MMESprayTest.esp")' in native
assert 'during the requested Milk Show.' in context and 'during the requested Milk Show.' in bridge
assert 'outcome == 6' in context and 'Thank {{ caster }} with one delighted, cheeky compliment' in context
assert 'asked for this splash and were ready for it' in context
assert 'watching the Milk Show {{ recipient }} requested from {{ caster }}' in context
show = control.split('Function BeginShow(')[1].split('Bool Function ReadyToCast(')[0]
assert 'deadline = firstJet + 10.0' in show and 'MMESprayAssist.Probe(owner,patron' in show
assert 'complete && confirmedSplash' in show and 'AbortShow' in control
assert show.count('PaySpellMilk(1.0)') == 1
assert show.count('SprayOutcome(owner,patron,6,speak,4,reaction)') == 1
assert show.index('confirmedSplash = MMESprayAssist.Probe') < show.index('SprayOutcome(') < show.index('Function FinishShow(')
assert all(effect not in show for effect in ('Hit(', 'Burst(', 'Spend(', 'Stamina', 'Recharge(', 'CountCast(', 'React('))
tick = show.split('Function UpdateShow()')[1].split('EndFunction')[0]
finish = show.split('Function FinishShow(')[1].split('EndFunction')[0]
assert tick.index('>= deadline') < tick.index('StopFlow(false,true)') < tick.index('HoldingShow(patron)')
assert 'FreeToHelp()' not in tick and 'If remaining <= 0.0' in show
assert finish.index('HoldingShow(patron)') < finish.index('MMESprayAssist.Probe(') < finish.index('ReturnHands()') < finish.index('PaySpellMilk(1.0)')
assert 'room = None' not in control
assert control.index('If !PrepareBody()') < control.index('PO3_SKSEFunctions.CastEx(owner,channel,aim,owner,0)')
assert 'owner.SetRestrained(true)' in control and 'owner.SetRestrained(false)' in control
assert control.index('If !PrepareBody()') < control.index('IdleStaticPoseBStart') < control.index('PO3_SKSEFunctions.CastEx(owner,channel,aim,owner,0)')
assert 'MMESprayAssist.HoldSeconds(sillyFight,aidCast,playful)' in control
assert 'deadline = firstJet + duration' in control
stop = control.split('Function StopFlow(')[1].split('EndFunction')[0]
assert stop.index('IsCasting(owner,channel)') < stop.index('owner.InterruptCast()') < stop.index('showDone = false\n    EndIf') < stop.index('stoppedAt = MMEExtensionsNative.MilkLeakTime()') < stop.index('FinishShow(showDone && current,stoppedAt)')
pending_turn = control.split('Event OnUpdate()')[1].split('If !active\n        CheckFight()')[0]
assert pending_turn.index('IsCasting(owner,spray)') < pending_turn.index('BeginFlow()') < pending_turn.index('Assist()')
assert 'retriedEnemy = aim' in stop and stop.index('retriedEnemy = aim') < stop.index('ReturnHands()')
assert 'If sustainedAttack && mageOrders' in stop and 'If allowAid && current && !switching' in stop
assert stop.index('MMESprayAssist.Pick(') < stop.index('StartStream(patient,true,false)') < stop.index('NextTurn()')
assert 'finished = tick >= deadline' in control and 'Min(tick,deadline) - firstJet - billedSeconds' in control
assert 'SpendNPC(delta,finished)' in control and 'seconds * milkPerInterval / milkPeriod' in control and 'elapsed -=' not in control
assert 'owner.AddToFaction(helperPose)' in control and 'owner.RemoveFromFaction(helperPose)' in control
assert 'If mending || !active' in control and 'MMESprayAssist.Claim(target,sillyFight)' in control
assert control.count('Burst(aim,maid)') == 1
aiming = Path(__file__).with_name('MMESprayAssist.psc').read_text()
assert 'HasLOS(' not in aiming.split('Actor Function Pick(')[0]
assert 'caster.HasLOS(ally)' in aiming and 'caster.HasLOS(p)' in aiming
assert control.index('owner.SetAngle(') < control.index('MMESprayAssist.Probe(owner,aim,') < control.index('PO3_SKSEFunctions.CastEx(owner,channel,aim,owner,0)')
assert 'If intended && struck != intended' in aiming
retry = control.split('Bool Function StartStream(')[1].split('EndFunction')[0]
handoff = retry.split('If performance',1)[1].split('ElseIf heal',1)[0]
assert retry.index('MMESprayAssist.Wounded(') < retry.index('If heal && MMEExtensionsNative.PatronReserved(owner)') < retry.index('assisting = true') < retry.index('owner.GetWornForm(4)')
assert handoff.count('Utility.Wait(0.2)') == 1 and handoff.count('ReadyForShow(target)') == 2
assert handoff.count('MMEPatronOptions.SplashState(owner,target,performance)') == 2
assert retry.index('If checkCover') < retry.index('MMESprayAssist.Probe(owner,target,reach,false) != target') < retry.index('checkCover = false') < retry.index('assisting = true')
assert control.index('MMESprayAssist.Probe(owner,aim,') < control.index('checkCover = true') < control.index('PO3_SKSEFunctions.CastEx(owner,channel,aim,owner,0)')
assert 'nextHeal = now + delay' in control and 'MMESprayAssist.Delay(options[19],options[54])' in control
assert 'MMESpray.RescueUntil' in control and 'ConfirmRescue()' in control
assert 'outcome == 4' in context and 'MMESpraySpell34' in context
assert 'patchAt = now + reactionPeriod' in control
assert 'GetWornItemId(4)' in control and 'EquipItemById' in control
assert stop.index('Dress()') < stop.index('AfterSpray(')
assert control.count('RequestLeak(') == 1
assert 'options.Length != 92' in control and 'MMESpraySettings.Read(16)' in bridge
assert control.count('loopID = PlayStream()') == 2 and 'castSession == MMEExtensionsNative.GetMovementSlapSession()' in stop
assert stop.index('loopID = -1') < stop.index('If current && instance >= 0') < stop.index('Sound.StopInstance(instance)')
assert 'Bool leak = flowed && current' in stop and 'If current\n        AwardXP()' in stop
assert 'stream.Recover()' in settings and 'MMESprayRoster.Control(p)' in settings
assist = control.split('Function Assist()')[1].split('EndFunction')[0]
assert assist.index('pendingSession != MMEExtensionsNative.GetMovementSlapSession()') < assist.index('MMESprayAssist.Pick')
assert 'UnregisterForUpdate()' in control.split('Function CancelSpray()')[1].split('EndFunction')[0]
pose = control.split('Function PoseCast(')[1].split('EndFunction')[0]
assert pose.index('IdleStaticPoseBStart') < pose.index('If playful || showTicket') < pose.index('Utility.Wait(0.38)') < pose.index('MilkCastReady(owner,aim,true,true')
assert 'While poseResult == 0 && steps < 5' in pose and 'Return poseResult == 1' in pose
directed = control.split('Function LaunchDirected(')[1].split('EndFunction')[0]
assert directed.index('!PoseCast(session,false)') < directed.index('!ReadyToCast(buying)') < directed.index('PO3_SKSEFunctions.CastEx(owner,channel')
assert 'MMESprayAssist.Wounded(owner,patient,' in control
claim = bridge.split('Function TryMilkReply(')[1].split('EndFunction')[0]
assert claim.index('IntListAdd') < claim.index('SubmitMilkReply(') < claim.index('IntListRemove')
assert 'IntListClear(None,"MME.Spray.VoiceClaim")' in settings
assert '&& ClaimReply(6,now)' in control
assert control.count('&& options[15] && target != Game.GetPlayer() && ClaimReply(resultCode,now)') == 2
reply = control.split('Function ClaimReply(')[1].split('EndFunction')[0]
assert reply.index('resultCode == 7') < reply.index('options[62]') < reply.index('options[85]') < reply.index('If !chance') < reply.index('Utility.RandomInt(1,100)') < reply.index('Return roll <= chance')
submit = bridge.split('Function SubmitMilkReply(')[1].split('EndFunction')[0]
assert submit.index('If ticket != pending') < submit.index('now - pending >= 0.35') < submit.index('DirectNarration(')
assert submit.index('DirectNarration(') < submit.index('If result != 0') < submit.index('SetFloatValue(None,"MME.Spray.NextVoice"') < submit.index('SetFloatValue(None,"MME.Spray.LastFearVoice"')
assert 'UnsetFloatValue(None,"MME.Spray.LastFearVoice")' in settings
controller = (gen/'MMEAlertsController.psc').read_text()
assert 'Event OnMilkReply(' in controller and 'MMEExtensions_MilkReply' in bridge
assert 'MME.Spray.PendingReply' in settings and 'MME.Spray.PendingReply' in submit
assert 'Utility.Wait(0.4)' in controller and 'MMEAlertsSkyrimNet.TryMilkReply(caster,recipient,fact,0,ticket)' in controller
assert 'ApplyFearDuration(Read(84))' in settings and 'ApplyFearDuration(amount)' in settings and 'SetNthEffectDuration(0,' in settings
assert 'Int delay = options[61]' in control and control.count('SprayFearTimed(owner,target,serial,chance,logging,delay)') == 2
assert b'SprayFearTimed' in native_bytes
assert 'ticket && target != fleeing' in control and 'If lost > 0 && target != fleeing' in control
publish = control.split('Function Publish(')[1].split('EndFunction')[0]
assert publish.index('submitted = Utility.GetCurrentRealTime()') < publish.index('MMEAlertsSkyrimNet.SprayOutcome(') < publish.index('Float returned = Utility.GetCurrentRealTime()')
assert 'Utility.RandomInt(0, 7)' in control and 'options[14]' in control
assert 'Bool speak = !silent && resultCode && options[15]' in publish and 'target.IsChild()' in control
hit = control.split('Function Hit(Actor target, Float delta, Int hands = 0)',1)[1].split('EndFunction',1)[0]
bolt_hit = control.split('Function LanceHit(',1)[1].split('EndFunction',1)[0]
death = control.split('Function FinishHit(',1)[1].split('EndFunction',1)[0]
for block, amount in ((hit, "power * delta"), (bolt_hit, "damage")):
    assert block.count("DamageActorHealth(") == 1
    assert f"PO3_SKSEFunctions.DamageActorHealth(target,{amount},owner)".replace(' ','') in block.replace(' ','')
    assert 'DamageActorValue("Health"' not in block
    assert block.index("DamageActorHealth(") < block.index("FinishHit(") < block.index("TryFear(")
for block, health in ((hit, 'prior'), (bolt_hit, 'before')):
    guard = block.index(f'If {health} <= 0')
    apply = block.index('PO3_SKSEFunctions.DamageActorHealth(')
    assert block.index(f'{health} = target.GetActorValue("Health")') < guard < apply
    assert 'Return' in block[guard:apply]
assert death.index('!target.IsDead()') < death.index('target.GetKiller()') < death.index('If killer != owner && !teamKill') < death.index('SprayOutcome(owner,target,10,false')
assert 'killer == Game.GetPlayer() && owner.IsPlayerTeammate() && requested >= prior' in death
plugin = (Path(__file__).resolve().parents[2]/'src/Plugin.cpp').read_text()
impact = plugin.split('std::vector<float> PlayerMilkHit(',1)[1].split('\n    }',1)[0]
assert impact.index('session != GetMovementSlapSession') < impact.index('target->IsChild()') < impact.index('target->DoDamage(amount, player, false)')
assert impact.index('enemy && before <= 0.f') < impact.index('target->DoDamage') < impact.index('RestoreActorValue(health, amount)') < impact.index('result[2] = values->GetActorValue')
assert 'const float amount = units * (enemy ? harm : aid);' in impact
assert impact.count('->DoDamage(') == impact.count('->RestoreActorValue(') == 1
assert control.count('RestoreActorValue("Health"') == 1 and 'patient.RestoreActorValue("Health",amount)' in control
feedback = control.split('Function Glow(')[1].split('EndFunction')[0]
assert 'effect.Play(patient,duration)' in feedback and '.Cast(' not in feedback and 'RestoreActorValue' not in feedback
assert 'target->IsHostileToActor(player) || player->IsHostileToActor(target)' in impact
assert 'blast && enemy && amount == 0.f' in impact and 'if (enemy && amount > 0.f)' in impact
assert b'MilkCastingReady' in native_bytes and b'SetMilkBlastSpeed' in native_bytes
# Both hands of an NPC volley share the player's projectile setting and one contact.
speed = plugin.split('bool SetMilkBlastSpeed(')[1].split('\n    }')[0]
assert '0x82B' in speed and 'bolt->data.speed' in speed
assert 'SetMilkBlastSpeed(amount)' in settings and 'SetMilkBlastSpeed(Read(88))' in settings
assert 'volleyBolt = files->LookupForm<RE::BGSProjectile>(0x82B,' in native
pair = native.split('int VolleyShot(')[1].split('\n    }')[0]
assert 'volleyBolt->data.speed' in pair and 'flight.points = {left->world.translate,right->world.translate}' in pair
assert 'BreastMagic L' in pair and 'BreastMagic R' in pair
combat = (Path(__file__).resolve().parents[2]/'src/MilkCombat.cpp').read_text()
contact = combat.split('void Impact(')[1].split('\n    }')[0]
assert contact.count('->DoDamage(') == 1 and contact.index('flights.erase(') < contact.index('->DoDamage(') < contact.index('!v.notified')
assert 'MME_VolleyHit_' in contact and 'v.pressure ? 1.f : 0.f' in contact
for block in (hit, bolt_hit):
    assert block.count('PlayerMilkHit(') == 1 and block.index('PlayerMilkHit(') < block.index('FinishHit(') < block.index('QueueReaction(')
    assert 'Utility.Wait' not in block
reaction = control.split('Event PlayerReaction(')[1].split('EndEvent')[0]
assert reaction.index('reactionTargets[index] != target') < reaction.index('ClaimMilkPush(') < reaction.index('PushActorAway(')
assert 'Utility.Wait' not in reaction and 'reactionIDs[index] = 0' in reaction
assert 'If result == 0' in reaction and reaction.count('SprayImpact(') == 1
assert 'FinishHit(target,false,prior,power * delta,hands)' in hit and 'FinishHit(target,true,before,damage,hands)' in bolt_hit
fatal = bridge.split("If resultCode == 10",1)[1].split("; Keep the event",1)[0]
assert 'MilkFact(' in fatal and 'TryMilkReply(' not in fatal and 'Return' in fatal

assert 'TakeSpraySeconds(' not in control and 'delta *= 2' not in control
spend = control.split('Function Spend(')[1].split('EndFunction')[0]
assert 'Bool playerCast = frame[0] != 0' in spend and 'frame = None' not in spend
assert 'npcFrame = new Int[1]' in control and 'Spend(seconds,finished,npcFrame)' in control
assert 'If !struck && lostShot' in spend and 'lostShot = !struck' in spend
assert spend.index('Float charge = seconds') < spend.index('billedSeconds += seconds') < spend.index('Hit(struck,seconds)')
assert 'If !playerCast\n            RegisterForSingleUpdate(0.25)' in spend
assert 'TakeSprayHands(' not in control and 'ProbeSprayHand(' not in control
frame = control.split('Function ApplyPlayerFrame(')[1].split('EndFunction')[0]
assert 'handMs = frame[1] + frame[2]' in frame and 'finished = frame[3] == 0' in frame
assert frame.index('playerStream = serial') < frame.index('BeginFlow()') < frame.index('Spend(handMs * 0.001,finished,frame)')
resolve = control.split('Function ResolveHands(')[1].split('EndFunction')[0]
assert resolve.index('TakeSprayHit(frame[4],reach)') < resolve.index('TakeSprayHit(frame[5],reach)') < resolve.index('frame[0] != playerStream')
assert resolve.index('left == right') < resolve.index('Hit(left,seconds,3)') < resolve.index('Hit(left,leftTime,1)') < resolve.index('Hit(right,seconds - leftTime,2)')
assert 'MMEExtensionsNative.StopMilkHand(bolt,hand)' in control
assert 'equipLeft = performance && owner == Game.GetPlayer()' in control
assert 'playerShow && leftGear != spray' in control and 'owner.UnequipSpell(spray,0)' in control
assert 'MMEExtensionsNative.SprayHands(owner,spray)' in control
assert control.count('        ListenPlayer()') == 2
assert 'RegisterForModEvent("MMESpray_PlayerBurst","PlayerBurst")' in control
assert 'RegisterForModEvent("MMESpray_PlayerFlow","PlayerFlow")' in control
assert 'MMEExtensionsNative.ListenSprayFrames(true)' in control and 'MMEExtensionsNative.ListenSprayFrames(false)' in control
player = control.split('Function RunPlayer(')[1].split('EndFunction')[0]
assert player.index('NextSprayFrame()') < player.index('ApplyPlayerFrame(frame)') < player.index('processingPlayer = false') < player.index('AfterSpray()')
assert player.index('NextMilkBlast()') < player.index('MilkBlastPartner(ticket)') < player.index('TakeMilkHit(ticket)') < player.index('FireLance(None,hand,partner > 0,releaseSession,ticket,partner)') < player.index('processingPlayer = false') < player.index('FinishBlast(')
assert 'Min(now - last, 0.5)' not in control
assert control.count('Hit(struck,seconds)') == 1 and 'MMESprayAssist.Probe(owner,intended' in control
assert 'If playful && (owner.IsInCombat()' in hit and 'MMESprayAssist.Playmate(owner,target' in control
assert hit.index('Publish(target,ticket,1,now,splashLine,hands)') < hit.index('React(target,slot,now)\n        Return') < hit.index('PO3_SKSEFunctions.DamageActorHealth')
assert '!outcomes ||' in control and 'outcomes = new Int[8]' in control
assert hit.index('Int lastResult = outcomes[slot]') < hit.index('PlacePatch(') < hit.index('Publish(')
assert 'GetMagnitude' not in control and 'GetActorValue("Restoration' not in control
assert hit.index('PlacePatch(target') < hit.index('If foe') and hit.index('PlayerMilkHit(') < hit.index('PlacePatch(target')
wardrobe = control.split("Bool Function PrepareBody()")[1].split("Function Block(")[0]
assert wardrobe.index("MMESprayWardrobe.Inspect") < wardrobe.index("If reasonCode <= 0 && owner.GetWornForm") < wardrobe.index("MMESprayWardrobe.Mode(owner)") < wardrobe.index("owner.UnequipItem")
block = control.split('Function Block(')[1].split('EndFunction')[0]
assert block.index('InterruptFlow()') < block.index('StopMilkHand(bolt)') < block.index('StopFlow()') < block.index('Debug.Notification')
assert 'checkedFitting == MMEExtensionsNative.GetWornItemAttachmentClass(owner,body)' in wardrobe
assert "If reasonCode < 0 || MMESprayWardrobe.Mode(owner) == 0" in wardrobe
assert "MMESprayWardrobe.Mode(owner) == 2 && HoldingMagic() && MMESprayWardrobe.Eligible(owner)" in control
assert "If (held || active) && !MMESprayWardrobe.Eligible(owner)" in control
assert wardrobe.index("MMESprayWardrobe.Locked(owner,body)") < wardrobe.index("If reasonCode < 0")
refresh = Path(__file__).with_name('MMESprayRoster.psc').read_text().split('Function Refresh(')[1]
assert "boltTickets = None" not in control and "reportAt = None" not in control
assert 'Wants(' not in refresh and refresh.count('Trained(a') == 2
assert 'maids.Find(known) < 0' in refresh and 'Apply(known,false)' in refresh
assert '|| !Eligible(a)' in refresh and 'If taught' in refresh and 'Apply(a,false)' in refresh
assert refresh.index('a != playerRef') < refresh.index('If !npcSpray') < refresh.index('npcJet = JetSpell(a)')
assert 'a.HasSpell(npcSpray) != (attack || aidOnly) || a.HasSpell(npcJet) != attack' in refresh
assert 'attack || TemporarySpells(a)' in refresh and 'attack || aidOnly' in refresh
generated = (gen/'MMEAlertsController.psc').read_text()
assert generated.count("MMESprayWardrobe.Refresh(true)") == 3
scan = generated.split("Function ScanNearbyMilkMaids(")[1].split("EndFunction")[0]
assert scan.index("CheckCapacityCrossings(") < scan.index("MMESprayRoster.Refresh()") < scan.index("MMESprayRoster.Observe(")
assert "If !removedBody" in wardrobe and "EquipItemById(body, copyID" in control
assert "MMESpray.Strip" not in control
for event in ("OnObjectEquipped","OnObjectUnequipped","OnEffectStart","OnLoad"):
    assert "SyncWardrobe()" in control.split("Event "+event+"(")[1].split("EndEvent")[0]
print('Verified spray placement, wardrobe, reaction timing and leak handoff')

assert 'MMESpraySpell33' in context and 'source_id, "MME.Spray.Active"' in context
assert 'MMESprayRoster.Observe(nearbyActors)' in (gen/'MMEAlertsController.psc').read_text()
view = next(root.rglob('index.html')).read_text()
ui = (gen/'MMEMaidRosterUI.psc').read_text()
assert all(k in ui and k in view for k in ('spray_on','spray_off','aid_on','aid_off','silly_on','silly_off','silly_default','reserve_on','reserve_off','reserve_default','strip_on','strip_off','strip_equipped','strip_default'))
assert 'MMESprayWardrobe.SetMode(student,armorChoice)' in ui and 'strip = MMESpraySettings.ArmorMode()' in ui
assert 'MMESprayRoster.Choose' in ui and 'NPCs Learn Milk Magic' in page
assert 'MMESprayAssist.Delay(' in control and 'owner.InterruptCast()' in control
assert 'StartAttackDelay(false)' in control
lance = control.split('Function FireLance(')[1].split('EndFunction')[0]
assert lance.index('If playerCast') < lance.index('If HasReserve()') < lance.index('If options[47] <= 0') < lance.index('If !playerCast && !Allowed(bottle != None,true)') < lance.index('!PrepareBody()') < lance.index('CountCast("Lance",1,sillyFight)')
assert assist.index('MilkNeedsAid(') < assist.index('MMESprayAssist.Pick(') < assist.index('StartStream(target,true,false)') < assist.index('FireLance(enemy)')
assert assist.index('!owner.HasLOS(enemy)') < assist.index('owner.GetDistance(enemy) > reach') < assist.index('If options[47] > 0') < assist.index('FireLance(enemy)')
volley = control.split('Function FireVolley(')[1].split('EndFunction')[0]
assert lance.index('AimAttack(owner,enemy,false') < lance.index('!PrepareBody()') < lance.index('FireVolley(enemy,cost,bottle,available)') < lance.index('Return launched')
assert lance.index('!ShotsAllowed(cost)') < lance.index('StartAttackDelay(true)') < lance.index('PaySpellMilk(cost)')
assert volley.index('ShotsAllowed(cost)') < volley.index('If count < 1') < volley.index('TakeHands(enemy,bolt)') < volley.index('PoseCast(session,true)') < volley.index('StartMilkVolley(')
assert volley.index('StartMilkVolley(') < volley.index('MilkVolleyResult(ticket,cancel)') < volley.index('If fired <= 0') < volley.index('StartAttackDelay(true)') < volley.index('CountCast("Lance",fired,rapid)')
assert 'Math.Floor((available + 0.00001) / cost)' in volley and 'cost * fired' in volley
assert 'rapid != sillyFight' in volley and 'session != MMEExtensionsNative.GetMovementSlapSession()' in volley
assert 'MilkNeedsAid(' in volley and 'MMESprayAssist.Pick(' in volley
assert 'RegisterForModEvent("MME_VolleyHit_" + owner.GetFormID(),"VolleyHit")' in control
volley_hit = control.split('Event VolleyHit(')[1].split('EndEvent')[0]
assert volley.index('PressureReady(available,MMEState.Capacity(owner),options[65])') < volley.index('StartMilkVolley(') < volley.index('reach,pressure,options[91] * 0.25)')
assert volley_hit.index('value > 0') < volley_hit.index('TryKnock(target,9)') < volley_hit.index('TryFear(') < volley_hit.index('SprayImpact(') < volley_hit.index('BlastOutcome(')
assert 'DamageActorHealth(' not in volley_hit and 'PaySpellMilk(' not in volley_hit
assert lance.index('available = MME_Storage.getMilkCurrent(owner)') < lance.index('PaySpellMilk(cost)') < lance.index('QueueBlast(hand,available,ticket,paired)')
assert lance.index('burstCapacity = MMEState.Capacity(owner)') < lance.index('PaySpellMilk(cost)')
assert 'PaySpellMilk(charge,true)' in spend and control.count('PaySpellMilk(') == 5
assert volley.index('If fired <= 0') < volley.index('PaySpellMilk(bill)') < volley.index('RecordCost(bill)')
assert lance.index('PaySpellMilk(cost)') < lance.index('RecordCost(cost)')
assert 'LanceHit(' not in lance and 'QueueBlast(3 - hand,available,partner)' in lance
assert 'TakeMilkJetContact(recipient)' in control and 'slot = boltTickets.Find(ticket)' in control
assert 'LookupForm<RE::EffectSetting>(0x827, "MMESprayTest.esp")' in plugin
assert 'event->magicEffect == playerJetEffect && event->caster && event->caster->IsPlayerRef()' in plugin
assert 'MME::Spray::ConfirmJetEffect(event->target->As<RE::Actor>())' in plugin
assert 'contacts.Confirm(handle,now)' in native and 'contacts = {};' in native
assert lance.index('QueueBlast(hand,available,ticket,paired)') < lance.index('[Milk Jet] fired caster=')
assert 'LanceHit(recipient,boltSupply[slot],hands,' in control and 'If available >= cost * 2' in lance
tail = control.split('Function FinishBlast(')[1].split('EndFunction')[0]
assert tail.index('Utility.Wait(remaining)') < tail.index('StopBlast(session,endSound,instance)')
assert player.index('MilkLeakTime() >= blastEnd') < player.index('StopBlast(') < player.index('NextSprayFrame()')
audio = control.split('Function StopBlast(')[1].split('EndFunction')[0]
assert 'Utility.Wait' not in audio and audio.index('blastLoop != instance') < audio.index('Sound.StopInstance(instance)')
burst = control.split('Function LanceHit(',1)[1].split('EndFunction',1)[0]
assert burst.index('PressureReady(') < burst.index('TryKnock(target,9)') < burst.index('TryFear(') < burst.index('SprayImpact(')
jet_hit = control.split('Function Hit(',1)[1].split('EndFunction',1)[0]
assert jet_hit.index('fearChecked = true') < jet_hit.index('TryFear(') < jet_hit.index('TryKnock(target,8)') < jet_hit.index('SprayImpact(')
assert 'SprayKnock' in control and b'SprayKnock' in native_bytes
assert reply.index('resultCode > 7') < reply.index('options[85]')
assert 'UpdateContact(target,slot,ticket,outcome,now,hands,friendlyLine)' in jet_hit
assert 'ClearBlastContext()' in audio
blast_fact = control.split('Function BlastOutcome(')[1].split('EndFunction')[0]
for key in ('MME.Blast.Active', 'MME.Blast.Cast', 'MME.Blast.Result'):
    assert key in context and key in blast_fact
assert 'Game.AdvanceSkill("Restoration"' in control and 'Game.AdvanceSkill("Destruction"' in control
assert hit.index('If foe') < hit.index('If lost > 0 && impact') < hit.index('MMEExtensionsNative.SprayImpact(')
assert control.count('MMEExtensionsNative.SprayImpact(') == 6
assert 'MMEExtensionsNative.TrackSpray(owner,channel,logging)' in control
assert 'MMEExtensionsNative.TrackSpray(owner,None,logging)' in control
assert 'MMESpray.knockCooldown", 60)' in settings
assert 'MMESpray.staggerDelay", 60)' in settings and 'MMESpray.stagger", 1)' in settings
for binding in (b'WatchMilkCombat', b'BeginMilkMage', b'BeginMilkMageOrders', b'BeginMilkMageMovement', b'RearmMilkMage',
                b'MilkCastReady', b'MilkNeedsAid', b'MilkVolleyLimit', b'StartMilkVolley',
                b'MilkVolleyResult', b'AimMilkStream'):
    assert binding in native_bytes
    assert binding in (root/'Scripts/MMEExtensionsNative.pex').read_bytes()
assert control.count('WatchMage()') == 3 and 'BeginMilkMageMovement(owner,ordinaryShield,logging,reach,options[47] > 0)' in control
assert control.index('ordinaryShield.GetSlotMask() != 512') < control.index('ClassifyArmorQuiet(milk,ordinaryShield,owner)') < control.index('        WatchMage()')
assert 'If checkCover || owner.IsInCombat()' in retry
assert control.count('CountCast("') == 4 and 'CountCast(' not in spend
assert 'StorageUtil.AdjustIntValue(owner,"MMESpray.FightCasts",count)' in control
allowed = control.split('Function Allowed(')[1].split('EndFunction')[0]
assert 'If !costsAmmo || (buying && inFight)' in allowed and 'GetCombatState() != 0' in control
assert allowed.index('options[49] && options[73] && options[82] && !FreeCuirass()') < allowed.index('ShotsAllowed(0.0001)') < allowed.index('ShotsAllowed(0.0)')
assert assist.index('MMESprayAssist.Pick(') < assist.index('If mageOrders') < assist.index('FireLance(enemy)')
assert control.index('MMEMageAliases.Stop(owner)') < control.index('MMESprayAssist.ReturnItem(owner,savedRight')
assert 'inFight && duty == 2 && playerFighting' in control and 'If !helper && !fighting && !sharedFight' in control
assert 'If resuming && sillyFight && !support' in control
assert 'If healthyRoom && !inFight && !sillyFight && graceUntil <= 0 && owner.GetCombatState() == 0' in control
assert 'If updateOrders && mageOrders && sillyFight && !switching' in control
assert 'RearmMilkMage(' not in assist and 'rapid != sillyFight' in assist
assert assist.index('If !sillyFight') < assist.index('owner.GetEquippedSpell(1)') < assist.index('StartStream(enemy,false,false)')
assert 'support || !owner.IsInCombat()' in assist and 'MMESprayRoster.Duty(owner) != 2' in lance
assert 'holding && battleCast' in control and 'sillyFight && !battleCast' in control
assert 'RegisterForModEvent("MMEExt_CombatChanged","PlayerCombat")' in control and 'If !Game.GetPlayer().IsInCombat() || active || pending' in control
assert 'MMESprayRoster.Duty(caster) == 1' in aiming and 'support && !MMESprayRoster.CanHeal(owner)' in control
assert 'If !sillyFight && ((empty' in control and 'staminaCost = 0' in control
assert 'If sillyFight || HasReserve()\n            cost = 0' in lance
assert 'StorageUtil.SetFloatValue(patient,"MMESpray.AidUntil",nextHeal)' in control
assert 'If !rapid && StorageUtil.GetIntValue(patient,"MMESpray.AidSession"' in aiming
assert 'RescueUntil' in aiming and 'GetNoBleedoutRecovery' in aiming
print('Verified NPC controller, spell teaching, per-caster prompts and XP settings')

# Reserve spending belongs after the final shot or channel check, never in the tick loop.
reserve = Path(__file__).with_name('MMESprayReserve.psc').read_text()
select = reserve.split('Function SelectBottle(')[1].split('EndFunction')[0]
assert select.index('0x003534') < select.index('0x016364') < select.index('0x016368')
assert '0x016369' not in reserve and '0x0168CE' not in reserve
assert reserve.count('RemoveItem(bottle,1,true)') == 1 and 'after != before - 1' in reserve
assert 'AddItem(' not in reserve and 'EquipItem(' not in reserve
flow = control.split('Function BeginFlow(')[1].split('EndFunction')[0]
assert flow.index('npc && !PO3_SKSEFunctions.IsCasting(owner,channel)') < flow.index('Recharge(bottle)') < flow.index('Burst(aim,maid)')
aid_body = control.split('Function Burst(')[1].split('EndFunction')[0]
assert aid_body.index('If restored <= 0') < aid_body.index('CountCast("Aid",1,sillyFight)') < aid_body.index('Glow(patient)')
assert 'Glow(target,true)' in control and 'EndHealingFX(current)' in control
assert 'If waiveMilk || sillyFight' in flow and 'If sillyFight\n        staminaCost = 0' in flow
assert lance.index('available <= 0') < lance.index('AimAttack(owner,enemy,false') < lance.index('Return launched') < lance.index('Recharge(bottle)') < lance.index('CountCast("Lance",1,sillyFight)')
assert volley.index('If fired <= 0') < volley.index('Recharge(bottle)') < volley.index('CountCast("Lance",fired,rapid)')
assert '(!fueled || !HasReserve())' in control.split('Function Spend(')[1].split('EndFunction')[0]
purchase = control.split('Function Recharge(')[1].split('EndFunction')[0]
assert purchase.index('reserveBlocked = true') < purchase.index('MMESprayReserve.Consume(') < purchase.index('fueled = true') < purchase.index('MMESprayNotices.Reserve(')
assert control.count('StorageUtil.UnsetIntValue(owner,"MMESpray.Fueled")') == 1
admit = control.split('Function ShotsAllowed(')[1].split('EndFunction')[0]
assert 'sillyFight || (!inFight && graceUntil <= 0) || HasReserve() || !MMESprayRoster.Ammo(owner)' in admit
assert 'remaining = fightCapacity * options[90] * 0.01 - fightSpent' in admit
assert 'MilkVolleyLimit(options[89],options[56],spent,remaining,cost,options[90] > 0)' in admit
assert 'If !inFight' in admit and 'StorageUtil.GetIntValue(owner,"MMESpray.FightCasts",0)' in admit
plan = control.split('Function PlanStream(')[1].split('EndFunction')[0]
assert '!options[90] || options[89] == 2 || options[89] == 4' in plan
assert plan.index('options[89] == 1 && spent < options[56]') < plan.index('streamLimit = fightCapacity * options[90] * 0.01 - fightSpent')
assert flow.index('!PrepareBody()') < flow.index('!PlanStream(') < flow.index('!LaunchDirected(')
assert flow.index('!LaunchDirected(') < flow.index('If assisting && !playful && !showTicket && !mending') < flow.index('AimMilkStream(owner,aim)')
assert spend.index('!playerCast && streamLimit >= 0') < spend.index('charge = streamLimit - billedMilk') < spend.index('PaySpellMilk(charge,true)')
assert 'RecordCost(billedMilk)' in stop and 'RecordCost(' not in spend
assert 'If !Allowed(false,kindCode != 4) && !CanTryReserve()' in control
assert 'If !sillyFight && !Allowed(false,true) && !CanTryReserve()' in control
assert flow.index('Bool buying = empty && !waiveMilk && bottle != None') < flow.index('If npc && !Allowed(buying,!playful)') < flow.index('!PrepareBody()')
assert lance.index('bottle = ReserveBottle()') < lance.index('!Allowed(bottle != None,true)') < lance.index('!PrepareBody()')
fight = control.split('Function CheckFight()')[1].split('EndFunction')[0]
assert fight.index('RemainingGrace()') < fight.index('If !helper && !fighting && !sharedFight') < fight.index('inFight = false') < fight.index('graceUntil = MMEExtensionsNative.MilkLeakTime() + 5.0')
capture = control.split('Function CaptureBudget(')[1].split('EndFunction')[0]
assert capture.index('GetFloatValue(owner,"MMESpray.FightCapacity")') < capture.index('If fightCapacity <= 0') < capture.index('MMEState.Capacity(owner)') < capture.index('SetFloatValue(owner,"MMESpray.FightCapacity"')
assert 'fightSpent = StorageUtil.GetFloatValue(owner,"MMESpray.FightSpent")' in capture
clear = control.split('Function ClearBudget(')[1].split('EndFunction')[0]
assert 'ClearBudget()' in control.split('Function RemainingGrace(')[1].split('EndFunction')[0]
assert all(f'owner,"MMESpray.{key}"' in clear for key in ('FightCasts','FightCapacity','FightSpent','Fueled'))
assert fight.index('ElseIf !inFight') < fight.index('CaptureBudget()') < fight.index('ClearGrace()')
assert 'ElseIf (inFight || graceUntil > 0) && (kind == "Aid" || kind == "Lance" || (kind == "Spray" && !playful)) && MMESprayRoster.Ammo(owner)' in control
assert fight.index('ElseIf !inFight') < fight.index('reserveBlocked = credit != 0') < fight.index('ClearGrace()')
assert 'If savedSession == session && untilTime > now' in reserve
assert 'RegisterFor' not in fight and 'Utility.Wait' not in fight
assert 'fightAlly = target' in retry and 'fightEnemy = shotTarget' in lance
assert 'If inFight && (sillyFight || used || fightSpent > 0 || reserveBlocked) && !support && !fighting && !playerFighting && PartyStillFighting()' in control
assert 'MMESprayRoster.ChooseReserve(student,reserveChoice)' in ui
assert all(label in ui for label in ('ammo_on','ammo_off','MMESprayRoster.Ammo(candidate)','MMESprayRoster.ChooseAmmo(student,'))
print('Verified reserve bottle priority, launch guards, shared fight credit and NPC preferences')

# Check all three consumers against the same indices and legacy saves.
import json
keys = re.findall(r'Return "([^"]+)"',settings.split('Function Key(Int i)')[1].split('EndFunction')[0])
assert len(set(keys)) == len(keys) == 92
assert keys[69:] == 'knockCooldown reserveDuration rescueCooldown npcSprayBase npcAidCost sprayCharacterPower sprayMaidBonus blastCharacterPower blastMaidBonus npcSprayCharacterPower npcSprayMaidBonus npcBlastCharacterPower npcBlastMaidBonus npcSprayCost playerReserve fearDuration narrationChance healThreshold cuirassEfficiency blastSpeed ammoMode milkBudget npcJetInterval'.split()
assert '15.0 * strength / 100.0' in control and 'delay = options[69]' in control
assert 'MMEExtensionsNative.MilkSpellPower(' in settings.split('Function Scale(')[1].split('EndFunction')[0]
assert 'MMESpraySettings.Scale(' not in control
for block, slots in ((flow,[(72,78),(34,74),(35,74)]), (lance,[(40,76),(41,76),(47,80)]), (volley,[(47,80)])):
    calls = re.findall(r'MMEExtensionsNative\.MilkSpellPower\([^,\n]+,[^,\n]+,([^\n]+)\)',block)
    assert calls == [f'options[{base}],options[{bonus}],options[{bonus+1}]' for base,bonus in slots], calls
assert lance.rindex('MilkSpellPower(') < lance.index('PaySpellMilk(cost)')
assert volley.index('MilkSpellPower(') < volley.index('StartMilkVolley(owner,enemy,count,damage,')
assert all('MilkSpellPower(' not in block for block in (hit,bolt_hit,volley_hit,spend))
assert 'PlayerMilkHit(target,shotHarm,shotAid,units,shotSession,true,logging)' in burst
assert 'boltHarm[slot],boltAid[slot],boltCapacity[slot]' in control
assert keys[39:50] == 'lanceCost lanceDamage lanceHeal lanceMax lanceMaxHeal lanceCap lanceBonus lanceLimit npcLance npcLancePeak npcLanceCost'.split()
assert keys[50:64] == 'npcSprayDelay npcSprayVariation npcLanceDelay npcLanceVariation healVariation npcSprayDamage combatLimit silly reserve fearChance reactionMatch fearCooldown fearNarration fearNarrationDelay'.split()
assert keys[64:69] == 'highPressure pressureFullness pressureStrength slipChance slipCooldown'.split()
assert keys[:22] == 'enabled range milk period stamina level bonus cap flinch sound interval arousal notify cooldown volume narrate narrationDelay xp teach healDelay stagger staggerDelay'.split()
assert keys[22:33] == 'npcMilk npcPeriod npcStamina npcLevel npcBonus npcCap npcStagger npcAttack npcHeal npcBurst npcBurstBonus'.split()
assert 'If amount != -1 && !Write(i, amount)' in settings
assert 'SplitDefaults(p)' in settings.split('Function Write(')[1].split('StorageUtil.SetIntValue')[0]
assert 'SplitDefaults(p)' in settings.split('Function Sync()')[1].split('EndFunction')[0]
snap = settings.split('Function Snapshot(')[1]
assert 'sprayIDs.Length != 92' in page and 'values = new Int[92]' in snap
for i,default in (*enumerate((1,100,100,1,300),64),(70,30),(73,3),(82,3)):
    assert f'values[{i}] = StorageUtil.GetIntValue(p, "MMESpray.{keys[i]}", {default})' in snap.split('If npc')[0]
npc,player = snap.split('If npc')[1].split('Else')
assert 'values[88] = StorageUtil.GetIntValue(p, "MMESpray.blastSpeed", 2500)' in snap.split('If npc')[0]
for slot,default in ((49,3),(50,15),(51,5),(52,15),(53,5),(56,6),(89,3),(90,25),(91,2)):
    assert f'values[{slot}] = StorageUtil.GetIntValue(p, "MMESpray.{keys[slot]}", {default})' in npc
    assert f'values[{slot}] =' not in player and f'values[{slot}] =' not in snap.split('If npc')[0]
for slot,other in zip([2,3,4,5,6,7,20],range(22,29)):
    assert f'Inherit(p,"MMESpray.{keys[slot]}","MMESpray.{keys[other]}")' in settings
    if slot in (2,5,6,7):
        continue
    for branch,key in ((player,keys[slot]),(npc,keys[other])):
        assert f'values[{slot}] = StorageUtil.GetIntValue(p, "MMESpray.{key}",' in branch
for i in (2,5,6,7,22,25,26,27,36,37,38,42,43,44,45,46,48,55):
    assert f'values[{i}] =' not in snap and f'options[{i}]' not in control, keys[i]
assert 'Snapshot(playerRef,owner != playerRef)' in control
consider = control.split('Function Consider(')[1].split('EndFunction')[0]
assert consider.index('CanHeal(owner)') < consider.index('CanAttack(owner)') < consider.index('ReadOptions(false)') < consider.index('!Allowed(false,true)') < consider.index('pending = true')
assert all(f'MilkEstimate(preview[{i}])' in page for i in range(4))
assert all(f'MilkEstimate{i}' in page for i in range(4))
for i,channel in enumerate(('Damage','Healing','Damage','Healing')):
    preview_tip = page.split(f'State MilkEstimate{i}\n')[1].split('EndState')[0]
    assert channel in preview_tip and 'Milk Maid level' in preview_tip and 'one hand' in preview_tip
assert 'now >= nextHeal' in assist and 'now < nextAssist' in assist
assert 'GetDistance(enemy) > reach' in assist and '7.68' in assist
assert control.index('(aidCast && !options[30])') < control.index('If !PrepareBody()')
assert 'BurstAmount(level,options[31],options[32])' in control
assert hit.index('If options[30]') < hit.index('aid = healPower') < hit.index('PlayerMilkHit(')
assert hit.index('If !hands || !options[30]') < hit.index('Float change = resolved[2] - resolved[1]')
draw = page.split('Function DrawSpray()')[1]
headings = re.findall(r'AddHeaderOption\(MMELocalization.Text\("([^"]+)"',draw)
assert headings[:12] == ['General','NPC Combat','Milk Spray - Player','Milk Spray - NPCs','Milk Jet - Player','Milk Jet - NPCs','Healing','Emergency Milk Reserves','Stagger','Fear','Friendly Reactions','SkyrimNet'], headings[:12]
assert draw.index('sprayIDs[67]') < draw.index('Milk Jet - Player') < draw.index('sprayIDs[69]') < draw.index('Text("Healing")') < draw.index('sprayIDs[86]')
assert 'If hp < lowest' in aiming and 'If !rapid || ally.IsBleedingOut()' not in aiming
assert 'health < 1.0 && (health <= threshold' in aiming and 'MMESpray.healThreshold",50' in aiming
assert 'Shared Knockback' not in draw and 'SetSliderDialogInterval(0.5)' in page
assert 'SetInfoText(MMELocalization.Text(MMESpraySettings.Help(si)))' in page
texts = json.loads(Path(__file__).with_name('translations.json').read_text(encoding='utf-8'))
texts.update(json.loads(Path(__file__).with_name('notices.json').read_text(encoding='utf-8')))
for lang in ['ru','zh-CN','ko']:
    path=root/'SKSE/Plugins/StorageUtilData/MMEAlerts/Localization'/(lang+'.json')
    strings=json.loads(path.read_text(encoding='utf-8'))['strings']
    assert all(strings.get(key) for key in texts)
print('Verified player/NPC routing, shared cooldown, legacy MCP keys and three translations')

bundle = root/'SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions'
manifest = json.loads((bundle/'manifest.json').read_text())
actions = [entry['file'] for entry in manifest['invocation']['actions']]
assert len(set(actions)) == len(actions)
for kind in ['Aid','Spray','Burst','Playful']:
    name = 'MMEPlayfulMilkSpray' if kind == 'Playful' else 'MMERequestMilk'+kind
    path = 'actions/'+name.lower()+'.yaml'
    assert path in actions and (bundle/path).read_bytes() == (Path(__file__).parent/path).read_bytes()
    action = (bundle/path).read_text()
    assert 'executionFunctionName: '+name in action and 'Function '+name+'(Actor maid, String targetName)' in controller
    assert 'MMESpray.Voice'+('Aid' if kind=='Aid' else 'Attack') in action
    assert 'is_in_combat' not in action and 'name: targetName' in action
assert 'stream.RequestCast(target, kindCode)' in controller and 'empty && npc && aidCast && voiceAid' in control
generated = (gen/'MMEAlertsSkyrimNet.psc').read_text()
assert generated.endswith(bridge)
assert generated.count('A Milk Maid can squeeze her breasts to spray milk for fun, heal friends, or blast enemies.') == 1
attack = (bundle/'actions/mmerequestmilkspray.yaml').read_text()
assert 'blast a nearby enemy' in attack
for text in (context, bridge, attack):
    assert not any(word in text.lower() for word in ('scald', 'burn', 'hot milk'))
print('Verified four SkyrimNet spell actions, Milk Maid lore and the voice-only aid exception')
