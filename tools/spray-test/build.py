"""Build the Milk Magic plugin and assets for the installer or local development."""
import json
import shutil
import sys
import zlib
from pathlib import Path
from struct import pack, pack_into, unpack_from
from spell_audio import copy_spell_sound

release = sys.argv[-1] == '--release'
assets, out, motion, master = map(Path, sys.argv[1:-1] if release else sys.argv[1:])
base = 0x1000800

def sub(tag, data):
    if isinstance(data, str):
        data = data.encode() + b'\0'
    if isinstance(data, int):
        data = pack('<I', data)
    return tag.encode() + pack('<H', len(data)) + data

def rec(tag, idx, body):
    return pack('<4s5I', tag.encode(), len(body), 0, base + idx if idx >= 0 else 0, 0, 44) + body

def group(tag, body):
    return pack('<4sI4sIII', b'GRUP', len(body)+24, tag.encode(), 0, 0, 0) + body

def boss_bases():
    # A spawned chief can lack the dungeon's Boss marker. Skyrim discards many
    # editor IDs at load, so resolve the vanilla NPC IDs only at build time.
    with master.open('rb') as file:
        while header := file.read(24):
            tag, size, label = unpack_from('<4sI4s',header)
            if tag == b'GRUP' and label == b'NPC_':
                group_end = file.tell() + size - 24
                while file.tell() < group_end:
                    tag, length, flags, form = unpack_from('<4sIII',file.read(24))
                    if tag != b'NPC_':
                        raise ValueError('Unexpected Skyrim NPC group')
                    body = file.read(length)
                    if flags & 0x40000:
                        body = zlib.decompress(body[4:])
                    if body.startswith(b'EDID'):
                        name = body[6:].split(b'\0',1)[0].lower()
                        if b'boss' in name or b'chief' in name:
                            ordinary = name.startswith((b'lvlbanditboss',b'encbandit'))
                            yield form, ordinary
                return
            file.seek(size - 24 if tag == b'GRUP' else size, 1)
    raise ValueError('Missing Skyrim NPC group')

def effect(idx, name, flags):
    data = bytearray(152)
    ability = idx == 3
    pack_into('<IfIII', data, 0, flags, 0, 0, 0xffffffff if ability else 22, 0xffffffff)
    if idx in (32,41):
        # NPCs get a distinct Destruction spell. Keep the stream non-hostile
        # so an ally crossing its path never receives a hostile magic effect.
        pack_into('<I', data, 12, 20)
        pack_into('<ff', data, 144, 30.0, 12.0)
    pack_into('<f', data, 28, 1)
    pack_into('<f', data, 60, 1)
    pack_into('<7I', data, 64, 1, 0xffffffff,
              0 if ability else base, 0, 0 if ability else 2, 0 if ability else 2, 0xffffffff)
    if idx == 69:
        pack_into('<I',data,72,base+72)
    if idx in (39,41):
        pack_into('<I',data,72,base+43)
        pack_into('<I',data,80,1)
    body = sub('EDID','MMESpray'+name)
    if ability or idx in (39,41):
        script = b'MMESprayControl' if ability else b'MMEMilkLanceHit'
        body += sub('VMAD',pack('<4H',5,2,1,len(script))+script+b'\0\0\0')
    display = 'Milk Blast' if idx in (39,41) else name
    return rec('MGEF',idx,body+sub('FULL',display)+sub('DATA',data)+sub('DNAM',''))

def spell(idx, name, effects):
    ability = idx == 5
    body = sub('EDID','MMESpraySpell'+str(idx))+sub('OBND',bytes(12))+sub('FULL',name)
    if not ability and idx not in (34,54):
        body += sub('ETYP',0x13f45 if idx == 33 else 0x13f44)
    lance = idx in (40,42)
    desc = {4:'Use either hand to spray milk and heal friends or hurt enemies.',
            33:'Spray milk at an enemy.',34:'Heal a wounded ally.',
            40:'Use either hand to fire a high-pressure burst of milk. Heal a friend or harm an enemy at long range.',
            42:'Fire a high-pressure burst of milk at a distant enemy.'}.get(idx,'')
    body += sub('DESC','' if ability else desc)
    body += sub('SPIT',pack('<9I',0,1,int(ability),0,0 if ability else (1 if lance else 2),0 if ability else 2,0,0,6400 if lance else 0))
    for i in effects:
        body += sub('EFID',base+i)+sub('EFIT',pack('<fII',{4:8,33:4,40:25,42:13,5:0}.get(idx,8),0,0))
    return rec('SPEL',idx,body)

from mage_package import packages
from mage_alias import aliases
orders = packages()
mage_quest, mage_list = aliases([key for key, _ in orders])
header = sub('HEDR',pack('<fII',1.7,79+len(orders),0x855))+sub('CNAM','MME Extensions' if release else 'MME local QA')+sub('MAST','Skyrim.esm')+sub('DATA',bytes(8))
# Use a non-hostile projectile so a neutral hit does not start a fight.
effects = effect(1,'Spray',0x1C10) + effect(32,'Companion',0x1C10)
# Aid is visual only. A bystander cannot intercept the controller's single heal.
effects += effect(3,'Control',0x8E00) + effect(35,'Aid',0x1C10)
# A direct, scriptless stagger. Skyrim handles resistance and animation.
stun = bytearray(152)
pack_into('<IfIII', stun, 0, 0x8000, 0, 0, 0xffffffff, 0xffffffff)
pack_into('<f', stun, 28, 1)
pack_into('<f', stun, 60, 1)
pack_into('<7I', stun, 64, 33, 0xffffffff, 0, 0, 1, 3, 0xffffffff)
effects += rec('MGEF',37,sub('EDID','MMESprayStagger')+sub('DATA',stun)+sub('DNAM',''))
impact = rec('SPEL',38,sub('EDID','MMESprayImpact')+sub('OBND',bytes(12))+
             sub('SPIT',pack('<9I',0,1,0,0,1,3,0,0,0))+
             sub('EFID',base+37)+sub('EFIT',pack('<fII',0.5,0,0)))
# Direct, five-second Demoralize. Keep the two vanilla influence keywords
# and Confidence actor value. Persist the vanilla shader until fear ends.
fear = bytearray(152)
pack_into('<IfIII',fear,0,0x29913,0,0,21,0xffffffff)
pack_into('<f',fear,28,1)
pack_into('<f',fear,112,1)
pack_into('<I',fear,32,0x7D450)  # IllusionFearFXS
pack_into('<7I',fear,64,7,1,0,0,1,3,0xffffffff)
effects += rec('MGEF',66,sub('EDID','MMESprayFear')+sub('FULL','Milk Panic')+
               sub('KSIZ',2)+sub('KWDA',pack('<II',0x78098,0x424e0))+
               sub('DATA',fear)+sub('DNAM',''))
impact += rec('SPEL',67,sub('EDID','MMESprayPanic')+sub('OBND',bytes(12))+
              sub('SPIT',pack('<9I',0,1,0,0,1,3,0,0,0))+
              sub('EFID',base+66)+sub('EFIT',pack('<fII',100,0,5)))
# Visible, timed, self-only marker. No cast art, hit event or actor-value changes.
# Skyrim owns the countdown, including pauses, dispels and saved active effects.
reserve = bytearray(152)
pack_into('<IfIII',reserve,0,0x0C12,0,0,0xffffffff,0xffffffff)
pack_into('<f',reserve,28,1)
pack_into('<f',reserve,60,1)
pack_into('<7I',reserve,64,1,0xffffffff,0,0,1,0,0xffffffff)
title = 'Emergency Milk Reserves'
effects += rec('MGEF',77,sub('EDID','MMESprayReserveEffect')+sub('FULL',title)+
               sub('DATA',reserve)+sub('DNAM','Milk spells consume no milk for <dur> seconds. Both tanks are back in business!'))
impact += rec('SPEL',78,sub('EDID','MMESprayReserveSpell')+sub('OBND',bytes(12))+sub('FULL',title)+
              sub('SPIT',pack('<9I',0,1,0,0,1,0,0,0,0))+
              sub('EFID',base+77)+sub('EFIT',pack('<fII',0,0,15)))
model = Path('MaMi/MaMi_MilkStreamProjectile_01.nif')
from dual import twin_stream
(out/'Meshes'/model.parent).mkdir(parents=True,exist_ok=True)
source = (assets/'Meshes'/model).read_bytes()
jets = b''
for i, percent in enumerate(range(50,201,25)):
    idx = 0 if percent == 100 else 7+i
    path = model if not idx else model.with_name(f'MMESpray{percent}.nif')
    (out/'Meshes'/path).write_bytes(twin_stream(source,reach=percent/100))
    proj = sub('EDID','MMESprayJet'+(str(percent) if idx else ''))+sub('OBND',bytes(12))+sub('MODL',str(path))
    proj += sub('DATA',pack('<Ifff8Iff4Iff fII',0x80200,0,1000,768*percent/100,*([0]*8),2,5,0,0,0,0,10,0,.3,0,0))
    jets += rec('PROJ',idx,proj+sub('NAM1','')+sub('VNAM',1))
    # Keep the visible stream. The show already checks contact by ray, so
    # confine the engine's hit volume to the emitter to avoid combat chatter.
    visual = sub('EDID',f'MMEShowJet{percent}')+sub('OBND',bytes(12))+sub('MODL',str(path))
    visual += sub('DATA',pack('<Ifff8Iff4IfffII',0x80200,0,1000,1,*([0]*8),.05,0,0,0,0,0,10,0,.3,0,0))
    jets += rec('PROJ',70+i,visual+sub('NAM1','')+sub('VNAM',1))
effects += effect(39,'Lance',0x1C10) + effect(41,'LanceAttack',0x1C10)
lances = spell(40,'Milk Blast',[39]) + spell(42,'Milk Blast',[41])
blast = model.with_name('MMELance.nif')
art = Path(__file__).with_name('blast')
shutil.copyfile(art/blast.name, out/'Meshes'/blast)
texture = out/'Textures/MMEExtensions/MilkJetMist.dds'
texture.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(art/texture.name, texture)
proj = sub('EDID','MMELanceJet')+sub('OBND',bytes(12))+sub('MODL',str(blast))
# A zero-force missile carries the visual. The native release ray still owns the hit.
proj += sub('DATA',pack('<HHfff8Iff4IfffII',0,1,0,2500,6400,*([0]*8),.05,0,0,0,0,0,10,0,.25,0,0))
jets += rec('PROJ',43,proj+sub('NAM1','')+sub('VNAM',1))
effects += effect(69,'Performance',0x1C10)
show = spell(54,'Milk Show',[69])
plugin = rec('TES4',-1,header)+group('KYWD',b''.join(rec('KYWD',i,sub('EDID','MMEMage'+name)) for i,name in enumerate(('Enemy','Close','Far'),51)))+group('FACT',rec('FACT',6,sub('EDID','MMESprayPose')+sub('DATA',0))+rec('FACT',36,sub('EDID','MMESprayHelping')+sub('DATA',0)))+group('MGEF',effects)+group('SPEL',spell(4,'Milk Spray',[1])+spell(5,'Milk Spray Training',[3])+spell(33,'Milk Spray',[32])+spell(34,'Milk Spray Aid',[35])+show+impact+lances)+group('PROJ',jets)
# Use the eight locally supplied loops. Check rights before distribution.
# Skyrim's sound manager repeats the loop points until StopInstance.
markers = descriptors = b''
audio = Path('Sound/fx/MMESpray')
(out/audio).mkdir(parents=True,exist_ok=True)
for i in range(8):
    name = ('Spray' if i < 4 else 'Jet') + str(i%4+1)
    wav = 'MaMi_' + name + '_LPM.wav'
    copy_spell_sound(assets/'Sound/fx/MartialMilk/Loop'/wav, out/audio/wav)
    body = sub('EDID','MMESprayLoop'+name)+sub('OBND',bytes(12))+sub('SDSC',base+24+i)
    markers += rec('SOUN',16+i,body)
    desc = sub('EDID','MMESprayLoopSD'+name)+sub('CNAM',0x1eef540a)+sub('GNAM',0x71e63)
    desc += sub('ANAM',str(Path('data')/audio/wav))+sub('ONAM',0x10e425)
    desc += sub('LNAM',0x01001001)+sub('BNAM',bytes.fromhex('000080008400'))
    descriptors += rec('SNDR',24+i,desc)
# Target feedback only. Refer to Skyrim's Restoration assets without casting
# a second spell or granting extra health, experience or hit events.
def milk_glow():
    # Keep vanilla particle motion. The target meshes carry their own gold tint.
    with master.open('rb') as file:
        while header := file.read(24):
            tag, size, label = unpack_from('<4sI4s', header)
            if tag == b'GRUP' and label == b'EFSH':
                end = file.tell() + size - 24
                while file.tell() < end:
                    kind, length, flags, form = unpack_from('<4sIII', file.read(24))
                    body = file.read(length)
                    if kind != b'EFSH' or form != 0x12FD9:
                        continue
                    if flags & 0x40000:
                        body = zlib.decompress(body[4:])
                    name = sub('EDID','HealFXS')
                    if not body.startswith(name) or not body[-318:].startswith(b'DATA\x38\x01'):
                        raise ValueError('Unexpected Skyrim HealFXS layout')
                    shader = bytearray(body[-312:])
                    # Neutral fill, white rim and three pearly particle colors.
                    for offset, shade in ((16,3),(56,248),(188,82),(192,242),(196,74)):
                        shader[offset:offset+3] = bytes((shade,shade,min(255,shade+1)))
                    for offset in (20,60):
                        pack_into('<f',shader,offset,0.12)
                    return sub('EDID','MMEMilkHealFXS') + body[len(name):-318] + sub('DATA',shader)
                break
            file.seek(size - 24 if tag == b'GRUP' else size,1)
    raise ValueError('Missing Skyrim HealFXS')

plugin += group('EFSH',rec('EFSH',84,milk_glow()))
healing = b''
for index, (name, sound) in enumerate((('Stream',0x3E958),('Burst',0x3F361))):
    # RFCT stores art first, then shader. Shader alone keeps the glow white.
    healing += rec('RFCT',80+index,sub('EDID','MMEHeal'+name+'FX')+sub('DATA',pack('<III',0,base+84,0)))
    markers += rec('SOUN',82+index,sub('EDID','MMEHeal'+name+'Sound')+sub('OBND',bytes(12))+sub('SDSC',sound))
plugin += group('RFCT',healing)
plugin += group('SOUN',markers)+group('SNDR',descriptors)
# Private combat style for the active Silly Mode controller. Only magic scores.
style = sub('EDID','MMEMilkMageStyle') + sub('CSGD',pack('<10f',1,0,1,0,10,0,0,0,0,.25))
style += sub('CSME',bytes(32)) + sub('CSCR',pack('<4f',.6,.8,.3,.4))
style += sub('CSLR',pack('<f',.5)) + sub('CSFL',pack('<8f',*([.5]*8))) + sub('DATA',1)
plugin += group('QUST',rec('QUST',64,mage_quest))
plugin += group('PACK',b''.join(rec('PACK',key-base,body) for key, body in orders))
plugin += group('CSTY',rec('CSTY',44,style))
bases = list(boss_bases())
immune = sub('EDID','MMESprayBosses')+b''.join(sub('LNAM',form) for form,chief in bases if not chief)
chiefs = sub('EDID','MMESprayChiefs')+b''.join(sub('LNAM',form) for form,chief in bases if chief)
plugin += group('FLST',rec('FLST',65,mage_list)+rec('FLST',68,immune)+rec('FLST',79,chiefs))
(out/'MMESprayTest.esp').write_bytes(plugin)
if release:
    # Only FluidA is referenced by the stream. Omit the unused decal textures.
    (out/'Textures/MaMi').mkdir(parents=True, exist_ok=True)
    shutil.copyfile(assets/'Textures/MaMi/FluidA.dds', out/'Textures/MaMi/FluidA.dds')
else:
    shutil.copytree(assets/'Textures/MaMi',out/'Textures/MaMi',dirs_exist_ok=True)
# Milk FX animates its skinned meshes in its DLL. Use only its installed
# diffuse texture on our own floor patch, leaving the original NIF untouched.
old = rb'textures\puddle\decalpuddles.dds'
new = rb'textures\MilkFX\puddle.dds'
patch = (Path(__file__).resolve().parents[2]/'meshes/MMEExtensions/MilkSpill.nif').read_bytes()
# Skyrim puts four puddles on one sheet. Milk FX supplies one much lighter
# puddle, so sample the whole image and reduce the water shader's glow.
for u in (.002, .498):
    for v in (.002, .498):
        corner = pack('<ee', u, v)
        if patch.count(corner) != 1:
            raise ValueError('Unexpected MilkSpill texture coordinates')
        patch = patch.replace(corner, pack('<ee', 2*u, 2*v))
tint = pack('<4f', 1, .86, .76, 7.6)
if patch.count(tint) != 1:
    raise ValueError('Unexpected MilkSpill emissive color')
patch = patch.replace(tint, pack('<4f', 1, .95, .9, .35))
size = 4 + 9*4 + len(old) + len(rb'textures\puddle\decalpuddles_n.dds')
assert patch.count(pack('<I',size)) == 1 and patch.count(old) == 1
patch = patch.replace(pack('<I',size), pack('<I',size + len(new)-len(old)))
patch = patch.replace(pack('<I',len(old))+old,pack('<I',len(new))+new)
floor = out/'Meshes/MMEExtensions'
floor.mkdir(parents=True,exist_ok=True)
(floor/'SprayFX.nif').write_bytes(patch)
from squeeze import build_poses
build_poses(out, motion, master.parent.parent)
if not release:
    from elsie_poses import import_poses
    import_poses(master.parent, out)

# Keep optional SkyrimNet context with Milk Magic.
prompts = out/'SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/prompts/submodules/user_final_instructions'
prompts.mkdir(exist_ok=True, parents=True)
shutil.copyfile(Path(__file__).with_name('0790_mme_spray.prompt'), prompts/'0790_mme_spray.prompt')

# Keep the base bundle intact when players leave Milk Magic disabled.
bundle = prompts.parents[2]
events = bundle/'prompts/components/context/component_recent_events.prompt'
events.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(Path(__file__).with_name(events.name), events)
manifest = json.loads((Path(__file__).resolve().parents[2]/'SkyrimNet/manifest.json').read_text(encoding='utf-8'))
invocation = manifest['invocation']
invocation['purpose'] += ' A Milk Maid can also spray milk for fun, heal a friend, or attack an enemy.'
(bundle/'actions').mkdir(exist_ok=True)
for action in sorted(Path(__file__).with_name('actions').glob('*.yaml')):
    shutil.copyfile(action, bundle/'actions'/action.name)
    invocation['actions'].append(dict(file='actions/'+action.name, source_mods=invocation['actions'][0]['source_mods']))
(bundle/'manifest.json').write_text(json.dumps(manifest, indent=2)+'\n', encoding='utf-8')
