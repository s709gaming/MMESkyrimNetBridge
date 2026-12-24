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
for i in (7,8,10,11,12,13):
    assert records.pop(0x1000800+i)==b'PROJ'
assert records == {0x1000800+i: kind for i, kind in enumerate(
    [b'PROJ', b'MGEF', None, b'MGEF', b'SPEL', b'SPEL', b'FACT']) if kind}
assert {p.stem for p in (root/'Scripts').glob('*.pex')} == {'MMEAlertsMCM','MMEAlertsController','MMEAlertsSkyrimNet','MMESpraySettings','MMEExtensionsNative','MMESprayWardrobe','MMESprayControl','MMESprayHit','MMESprayTests'}
assert (root/'Textures/MaMi/FluidA.dds').exists()
assert (root/'Meshes/MaMi/MaMi_MilkStreamProjectile_01.nif').exists()
clips = list(root.rglob('*.hkx'))
assert clips and all(p.read_bytes()[16] == 8 for p in clips)
print(f'{len(records)+6} new records, no overrides, {len(clips)} 64-bit clips')
# BothHands and just one hit effect. Extra damage must not ride on the second jet.
assert data.count(b'ETYP\x04\x00' + (0x13f45).to_bytes(4, 'little')) == 1
assert data.count(b'EFID\x04\x00' + (0x1000801).to_bytes(4, 'little')) == 1
assert any(p.name == 'dmagaimconloop.hkx' for p in clips)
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
gen = root.parent/'source'
page = (gen/'MMEAlertsMCM.psc').read_text()
settings = (gen/'MMESpraySettings.psc').read_text()
assert 'Pages[5] = "Milk Spray"' in page
assert page.count('si = sprayIDs.Find(option)')==5
assert page.count(' = AddToggleOption("Friendly Flinching"')==1
for i in range(14):
    assert page.count(f'sprayIDs[{i}] =')==1
    assert settings.count(f'If i == {i}\n') >= 6
assert 'Pages[12] = MMELocalization.Text("Troubleshoot ")' in page
print('Verified seven paired range variants, 14 controls and page routing')

# This must enrich the existing spell turn, never start another conversation.
cue = Path(__file__).with_name('0790_mme_spray.prompt')
installed = root/'SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/prompts/submodules/user_final_instructions'/cue.name
assert installed.read_bytes() == cue.read_bytes()
context = cue.read_text()
assert context.count('{% if ') == context.count('{% endif %}')
assert 'triggeringEvent.type == "spell_cast"' in context
assert 'spell_editor_id == "MMESpraySpell4"' in context and b'MMESpraySpell4\0' in data
assert 'not is_hostile_to_actor(subject, player.UUID)' in context
assert 'MME.Spray.Cast' in context and 'MME.Spray.Active' in context
assert 'React playfully, in character.' in context
assert 'MME.Spray.Blocked' in context and 'cheeky toast' in context
assert 'get_scene_context' not in context
assert 'triggeringEvent.originatingActor == player.UUID' in context and ' with Milk Spray (' in context
assert 'outcome == 3' in context and 'outcome == 2' in context
assert 'subject = triggeringEvent.targetActor' in context
assert all(x not in context.lower().split('outcome == 1')[1] for x in ('heal','wound'))
bridge=Path(__file__).with_name('outcome.inc').read_text()
assert 'DirectNarration' not in bridge and bridge.count('RegisterShortLivedEvent(')==1
print('Verified optional cast, outcome and witness prompt guards')

# Guard the local overlay against an old DLL, a hard Milk FX dependency or extra timers.
assert b'PlaceSprayPuddle' in (root/'SKSE/Plugins/MMEExtensions.dll').read_bytes()
assert not (root/'SKSE/Plugins/MilkFX.dll').exists()
assert not (root/'Textures/MilkFX').exists()
mesh = (root/'Meshes/MMEExtensions/SprayFX.nif').read_bytes()
assert rb'textures\milkfx\puddle.dds' in mesh.lower()
assert b'decalpuddles.dds' not in mesh.lower()
control = Path(__file__).with_name('MMESprayControl.psc').read_text()
assert control.index('If !PrepareBody()') < control.index('Spend(0.1)')
assert control.count('RegisterForSingleUpdate(') == 1
assert 'patchAt = now + reactionPeriod' in control
assert 'GetWornItemId(4)' in control and 'EquipItemById' in control
stop = control.split('Function StopFlow()')[1].split('EndFunction')[0]
assert stop.index('Dress()') < stop.index('RequestLeak(')
assert control.count('RequestLeak(') == 1
assert control.index('PlacePatch(target') < control.index('If target.IsHostileToActor')
print('Verified spray placement, wardrobe, reaction timing and leak handoff')
