"""Generate the local SkyUI overlay and MCP settings from the same table."""
from pathlib import Path
import json
import sys

out = Path(sys.argv[1])
source = Path(__file__).resolve().parents[2]/'Source/Scripts'
# key, label, default, minimum, maximum, step, display suffix, help
rows = [
('enabled','Learn Milk Magic',1,0,1,1,'','Learn or forget Milk Spray and Milk Lance. Only Milk Maids can cast them.'),
('range','Spray Range',100,50,200,25,'%','Adjust the reach of both streams on your next cast.'),
('milk','Milk Cost',1,0,10,1,'','Milk spent per interval. Zero makes milk optional.'),
('period','Milk Cost Interval',5,1,30,1,' s','Seconds of spraying per payment. Short bursts count too.'),
('stamina','Stamina per Second',5,0,50,1,'','Stamina spent each second. Zero disables the cost.'),
('level','Level Multiplier',100,0,200,5,'%','Scale the damage and healing gained from levels. Zero keeps base strength.'),
('bonus','Maid Level Bonus',5,0,10,1,'%','Extra stream strength per Milk Maid level.'),
('cap','Level Cap',60,1,200,1,'','Caster levels above this limit give no extra strength.'),
('flinch','Friendly Stagger',1,0,1,1,'','Stagger friendly targets outside combat. Both spells share the cooldown.'),
('sound','Reaction Sounds',1,0,1,1,'','Play a fitting voice reaction. Respects the main sound switch.'),
('interval','Reaction Interval',2,1,15,1,' s','Seconds between sounds and arousal gains for each person.'),
('arousal','Arousal per Reaction',20,0,100,1,'','Arousal gained per reaction with a supported mod. Zero disables it.'),
('notify','Reaction Notifications',1,0,1,1,'','Show playful messages for friendly hits outside combat.'),
('cooldown','Notification Cooldown',5,1,60,1,' s','Seconds between messages across all targets.'),
('volume','Spray Volume',100,0,100,5,'%','Volume of the stream from the next cast. Zero mutes it independently of voices.'),
('narrate','Request Milk Magic Reactions',0,0,1,1,'','Ask a target to respond through SkyrimNet. Uses AI requests.'),
('narrationDelay','Narration Cooldown',15,5,60,5,' s','Seconds between forced replies across all targets, including new casts.'),
('xp','Skill Experience',100,0,300,25,'%','Earn Restoration for healing and Destruction for damage. Player only. Zero disables XP.'),
('teach','Teach Milk Maids',0,0,1,1,'','Teach eligible NPC Milk Maids. Magelight choices override this default.'),
('healDelay','Healing Cooldown',15,5,60,5,' s','Time before the same Maid can heal or receive another burst.'),
('stagger','Stagger Enemies',1,0,1,1,'','Damaging hits can stagger enemies.'),
('staggerDelay','Stagger Cooldown',15,5,60,5,' s','Seconds before the same enemy can stagger again, even if another Maid hits them.'),
]
# Keep the original MCP keys for the player. NPC controls share their ranges.
split = {2:22, 3:23, 4:24, 5:25, 6:26, 7:27, 20:28}
for original, index in split.items():
    key, *fields = rows[original]
    assert len(rows) == index
    if original in (5,6,7): fields[1] = {5:50,6:1,7:100}[original]
    if original==5:
        fields[-1] = 'Caster level sets stream strength. Minimum 8 per second.'
    rows.append(('npc' + key[0].upper() + key[1:], *fields))
rows.extend([
('npcAttack','Attack Enemies',1,0,1,1,'','Let NPC Milk Maids spray enemies in combat.'),
('npcHeal','Heal Allies',1,0,1,1,'','Let NPC Milk Maids heal you and wounded friends.'),
('npcBurst','Healing per Burst',40,1,200,1,'','Health restored once per aid cast, before the Maid level bonus.'),
('npcBurstBonus','Burst Level Bonus',1,0,10,1,'%','Extra burst healing per Milk Maid level.'),
])
rows.extend([
    ('sprayCost', 'Spray Milk Cost', 5, 0, 100, 1, '', 'Milk per stream each interval. Zero is free.'),
    ('sprayDamage', 'Spray Damage', 8, 0, 200, 1, '', 'Starting damage per second for one stream.'),
    ('sprayHeal', 'Spray Healing', 8, 0, 200, 1, '', 'Starting healing per second for one stream.'),
    ('sprayMax', 'Spray Peak Damage', 40, 0, 300, 1, '', 'Damage at the level cap before mastery.'),
    ('sprayMaxHeal', 'Spray Peak Healing', 40, 0, 300, 1, '', 'Healing at the level cap before mastery.'),
    ('masteryCap', 'Mastery Limit', 50, 0, 200, 5, '%', 'Maximum extra strength from Milk Maid levels.'),
    ('lanceCost', 'Lance Milk Cost', 5, 0, 100, 1, '', 'Milk spent per shot, even on a miss.'),
    ('lanceDamage', 'Lance Damage', 25, 0, 200, 1, '', 'Starting damage per shot.'),
    ('lanceHeal', 'Lance Healing', 25, 0, 200, 1, '', 'Starting healing per shot.'),
    ('lanceMax', 'Lance Peak Damage', 60, 0, 300, 1, '', 'Damage at the level cap before mastery.'),
    ('lanceMaxHeal', 'Lance Peak Healing', 60, 0, 300, 1, '', 'Healing at the level cap before mastery.'),
    ('lanceCap', 'Lance Level Cap', 60, 1, 200, 1, '', 'Set to one to disable level scaling.'),
    ('lanceBonus', 'Lance Maid Bonus', 5, 0, 20, 1, '%', 'Extra Lance strength per Milk Maid level.'),
    ('lanceLimit', 'Lance Mastery Limit', 50, 0, 200, 5, '%', 'Maximum extra Lance strength from mastery.'),
    ('npcLance', 'NPC Lance Damage', 25, 0, 200, 1, '', 'Starting damage per NPC shot.'),
    ('npcLancePeak', 'NPC Lance Peak', 60, 0, 300, 1, '', 'Damage at the NPC level cap before mastery.'),
    ('npcLanceCost', 'NPC Lance Milk Cost', 5, 0, 100, 1, '', 'Milk spent per NPC shot. Zero is free.'),
])
# Keep the prototype translations with the prototype. Preserve the active language.
loc = Path('SKSE/Plugins/StorageUtilData/MMEAlerts/Localization')
translations = json.loads(Path(__file__).with_name('translations.json').read_text(encoding='utf-8'))
headers = {39:'Milk Lance',0:'Player',18:'NPC Milk Maids',1:'Shared Settings',8:'Shared Reactions',15:'SkyrimNet'}
labels = {'Milk Spray','Spray Damage per Second', *headers.values(), *(r[1] for r in rows), *(r[7] for r in rows)}
assert translations.keys() == labels
for col,(language,folder) in enumerate([('ru','russian'),('zh-CN','chinese'),('ko','korean')]):
    base=source.parents[1]/'fomod/choices'/folder/'core'/loc/(language+'.json')
    pack=json.loads(base.read_text(encoding='utf-8'))
    for key,values in translations.items():
        assert len(values)==3 and all(values),key
        pack['strings'].setdefault(key,values[col])
    target=out.parent/'MME Milk Spray Test'/loc/base.name
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(json.dumps(pack,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def replace(s, a, b):
    assert s.count(a)==1,a
    return s.replace(a,b)
m = (source/'MMEAlertsMCM.psc').read_text(encoding='utf-8-sig')
m = replace(m,'Pages = new String[12]','Pages = new String[13]')
m = replace(m,'Pages.Length != 12','Pages.Length != 13')
for i in reversed(range(5,12)):
    m = m.replace(f'Pages[{i}]',f'Pages[{i+1}]')
m = replace(m,'    Pages[6] =','    Pages[5] = MMELocalization.Text("Milk Spray")\n    Pages[6] =')
m = replace(m,'Event OnPageReset(String page)','Int[] sprayIDs\nBool sprayPage\nEvent OnPageReset(String page)\n    sprayPage = false')
m = replace(m,'    ElseIf page == Pages[4]','    ElseIf page == Pages[5]\n        DrawSpray()\n    ElseIf page == Pages[4]')
player = (source/'MMEAlertsController.psc').read_text(encoding='utf-8-sig')
player = replace(player,'        MMEDwemerAttachment.ReportLegacy()', '        MMESpraySettings.Sync()\n        MMEDwemerAttachment.ReportLegacy()')
player = replace(player,'        MMEArmorFamiliarity.Observe(nearbyActors)','        MMEArmorFamiliarity.Observe(nearbyActors)\n        MMESprayRoster.Refresh()')
player = replace(player,'    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)','    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)\n    If candidate != Game.GetPlayer() && MMESprayRoster.Wants(candidate) && MMESprayRoster.Eligible(candidate)\n        MMESprayRoster.Apply(candidate,true)\n    EndIf')
player = replace(player,'    Float afterArmor = 0.0','    MMESprayRoster.Observe(nearbyActors)\n    Float afterArmor = 0.0')
(out/'MMEAlertsController.psc').write_text(player,encoding='utf-8')
m=replace(m,'Event OnConfigInit()', 'Event OnConfigInit()\n    MMESpraySettings.Sync()')
draw = ['Function DrawSpray()', '    sprayPage = true', f'    If !sprayIDs || sprayIDs.Length != {len(rows)}', f'        sprayIDs = new Int[{len(rows)}]', '    EndIf', '    SetCursorFillMode(TOP_TO_BOTTOM)', '    SetCursorPosition(0)']
# Line up the common options, then keep shared effects together below them.
order = [0,33,3,4,34,35,36,37,5,6,7,38,39,40,41,42,43,44,45,46,20,17,1,21,14,15,16,18,22,23,24,25,26,27,28,29,30,31,32,47,48,49,19,2,8,9,10,11,12,13]
assert sorted(order) == list(range(len(rows)))
for i in order:
    if i == 2:  # Legacy whole-unit MCP setting.
        draw.append("    sprayIDs[2] = -1")
        continue
    key,label,d,lo,hi,step,unit,helptext = rows[i]
    if i==18:
        draw.append('    SetCursorPosition(1)')
    if i in headers:
        draw.append(f'    AddHeaderOption(MMELocalization.Text("{headers[i]}"))')
    if i==38:
        draw.append('    AddSliderOption(MMELocalization.Text("Spray Damage per Second"), MMESpraySettings.Power(Game.GetPlayer()), "{2} /s", OPTION_FLAG_DISABLED)')
    get=f'MMESpraySettings.Read({i})'
    text=f'MMELocalization.Text("{label}")'
    method=f'AddToggleOption({text}, {get} == 1)' if hi==1 else f'AddSliderOption({text}, {get}, "{{0}}{unit}")'
    if i in (33,39,49):
        method=f'AddSliderOption({text}, {get} * 0.1, "{{1}}")'
    draw.append(f'    sprayIDs[{i}] = {method}')
draw.append('EndFunction')
for event,body in {
'Highlight':'SetInfoText(MMELocalization.Text(MMESpraySettings.Help(si)))',
'Select':'If MMESpraySettings.High(si) == 1\n    MMESpraySettings.Write(si, 1 - MMESpraySettings.Read(si))\n    ForcePageReset()\nEndIf',
'Default':'MMESpraySettings.Write(si, MMESpraySettings.Initial(si))\nForcePageReset()',
'SliderOpen':'SetSliderDialogStartValue(MMESpraySettings.Read(si))\nSetSliderDialogDefaultValue(MMESpraySettings.Initial(si))\nSetSliderDialogRange(MMESpraySettings.Low(si), MMESpraySettings.High(si))\nSetSliderDialogInterval(MMESpraySettings.StepSize(si))',
'SliderAccept':'MMESpraySettings.Write(si, Math.Floor(value + 0.5))\nForcePageReset()'}.items():
    if event == 'SliderOpen':
        body = 'If si == 33 || si == 39 || si == 49\nSetSliderDialogStartValue(MMESpraySettings.Read(si) * 0.1)\nSetSliderDialogDefaultValue(0.5)\nSetSliderDialogRange(0,10)\nSetSliderDialogInterval(0.1)\nElse\n'+body+'\nEndIf'
    if event == 'SliderAccept':
        body = 'If si == 33 || si == 39 || si == 49\nvalue *= 10.0\nEndIf\n'+body
    line=next(x for x in m.splitlines() if x.startswith('Event OnOption'+event+'('))
    m=replace(m,line,line+'\n    Int si = -1\n    If sprayPage && option >= 0\n        si = sprayIDs.Find(option)\n    EndIf\n    If si >= 0\n        '+body.replace('\n','\n        ')+'\n        Return\n    EndIf')
(out/'MMEAlertsMCM.psc').write_text(m+'\n'+'\n'.join(draw)+'\n',encoding='utf-8')
# Compile against the actual MME scripts and both sets of RaceMenu declarations.
race = Path(__file__).parent.parent/'mme-sdk/NiOverride.psc'
extra = Path(__file__).parent/'sdk/NiOverride.psc'
(out/'NiOverride.psc').write_text(race.read_text()+'\n'+'\n'.join(extra.read_text().splitlines()[1:]))
settings=Path(__file__).with_name('settings.inc').read_text()
for name,index in [('Key',0),('Initial',2),('Low',3),('High',4),('StepSize',5),('Help',7)]:
    string=index in (0,7)
    settings+=f'\n{"String" if string else "Int"} Function {name}(Int i) Global\n'
    for i,row in enumerate(rows):
        settings+=f'    {"" if not i else "Else"}If i == {i}\n        Return '+(f'"{row[index]}"' if string else str(row[index]))+'\n'
    settings+='    EndIf\n    Return '+('""' if string else '-1')+'\nEndFunction\n'
settings += f'\nInt Function Count() Global\n    Return {len(rows)}\nEndFunction\n'
settings += '\nFunction SplitDefaults(Actor p) Global\n    If StorageUtil.GetIntValue(p,"MMESpray.Split")\n        Return\n    EndIf\n'
for old,new in split.items():
    settings += f'    Inherit(p,"MMESpray.{rows[old][0]}","MMESpray.{rows[new][0]}")\n'
settings += '    StorageUtil.SetIntValue(p,"MMESpray.Split",1)\n    MMELog.MasterDiagnostic("[Milk Spray] separate NPC settings ready")\nEndFunction\n'
# Resolve the caster once. Do not read both sets of costs on every cast.
settings += f'\nInt[] Function Snapshot(Actor p, Bool npc = false) Global\n    Int[] values = new Int[{len(rows)}]\n'
def load(slot,index,pad='    '):
    key,_,default,*_ = rows[index]
    return f'{pad}values[{slot}] = StorageUtil.GetIntValue(p, "MMESpray.{key}", {default})\n'
for i in range(22):
    if i not in split:
        settings += load(i,i)
settings += '    If npc\n'
for i,j in split.items():
    settings += load(i,j,'        ')
for i in range(29,33):
    settings += load(i,i,'        ')
settings += '    Else\n'
for i in split:
    settings += load(i,i,'        ')
settings += '        values[29] = 1\n        values[30] = 1\n    EndIf\n'
for i in range(33,len(rows)):
    settings += load(i,i)
settings += '    Return values\nEndFunction\n'
(out/'MMESpraySettings.psc').write_text(settings)

bridge = (source/'MMEAlertsSkyrimNet.psc').read_text(encoding='utf-8-sig')
(out/'MMEAlertsSkyrimNet.psc').write_text(bridge+'\n'+Path(__file__).with_name('outcome.inc').read_text(), encoding='utf-8')

# Keep the optional Magelight roster independent of the release build.
roster = source.parents[1]/'fomod/choices/maid-roster-ui'
ui = (roster/'Source/Scripts/MMEMaidRosterUI.psc').read_text(encoding='utf-8-sig')
ui = replace(ui,'                    Int milkingMode =', """                    Int learned = -1
                    If MMESprayRoster.Eligible(candidate)
                        learned = candidate.HasSpell(MMESprayRoster.Jet(candidate)) as Int
                    EndIf
                    Int milkingMode =""")
ui = replace(ui,'+ ",\\"milkingMode\\":"', '+ ",\\"spray\\":" + learned + ",\\"milkingMode\\":"')
ui = replace(ui,'    If !isOrder && parts[2] != "patron"', """    If parts[2] == "spray_on" || parts[2] == "spray_off"
        ActionBusy = True
        Actor student = SnapshotActors[rowIndex] as Actor
        Bool learned = MMESprayRoster.Choose(student,(parts[2] == "spray_on") as Int)
        ActionBusy = False
        Trace("spray | actor=" + student + " | success=" + learned)
        RefreshRoster()
        Return
    EndIf
    If !isOrder && parts[2] != "patron" """.rstrip())
(out/'MMEMaidRosterUI.psc').write_text(ui,encoding='utf-8')
view = Path('Magelight/mmeextensions/views/roster')
html = (roster/view/'index.html').read_text(encoding='utf-8')
html = replace(html, 'const icons={follow:', "const icons={spray_on:'💦',spray_off:'💦',follow:")
html = replace(html, "   if(!player)actionButton('Find a Patron'", """   if(maid.spray===0||maid.spray===1){
    const knows=maid.spray===1;
    const jet=actionButton('Milk Magic: '+(knows?'On':'Off'),knows?'spray_off':'spray_on',false,knows?'Forget Milk Spray and Milk Lance.':'Learn Milk Spray and Milk Lance.');
    jet.classList.add(knows?'mode-auto':'mode-manual');
    jet.setAttribute('aria-pressed',String(knows));
   }
   if(!player)actionButton('Find a Patron' """.rstrip())
target = out.parent/'MME Milk Spray Test'/view
target.mkdir(parents=True,exist_ok=True)
(target/'index.html').write_text(html,encoding='utf-8')
