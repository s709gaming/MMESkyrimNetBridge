"""Generate the local SkyUI overlay and MCP settings from the same table."""
from pathlib import Path
import json
import sys

out = Path(sys.argv[1])
source = Path(__file__).resolve().parents[2]/'Source/Scripts'
# key, label, default, minimum, maximum, step, display suffix, help
rows = [
('enabled','Learn Milk Magic',1,0,1,1,'','Learn or forget Milk Spray and Milk Blast. Each spell uses both hands.'),
('range','Spray Range',100,50,200,25,'%','Adjust the reach of Milk Spray on your next cast.'),
('milk','Milk Cost',1,0,10,1,'','Milk spent per interval. Zero makes milk optional.'),
('period','Milk Cost Interval',5,1,30,1,' s','Seconds of spraying per payment. Short bursts count too.'),
('stamina','Stamina per Second',10,0,50,1,'','Stamina spent each second. Zero disables the cost.'),
('level','Level Multiplier',100,0,200,5,'%','Scale the damage and healing gained from levels. Zero keeps base strength.'),
('bonus','Maid Level Bonus',5,0,10,1,'%','Extra stream strength per Milk Maid level.'),
('cap','Level Cap',60,1,200,1,'','Caster levels above this limit give no extra strength.'),
('flinch','Friendly Stagger',1,0,1,1,'','Stagger friendly targets outside combat. Both spells share the cooldown.'),
('sound','Reaction Sounds',1,0,1,1,'','Play a fitting voice reaction. Respects the main sound switch.'),
('interval','Reaction Interval',2,1,15,1,' s','Seconds between sounds and arousal gains for each person.'),
('arousal','Arousal per Reaction',20,0,100,1,'','Arousal gained per reaction with a supported mod. Zero disables it.'),
('notify','Milk Spell Notifications',1,0,1,1,'','Show playful messages for milk spell hits, healing, rescues and reserve drinks.'),
('cooldown','Notification Cooldown',10,5,300,5,' s','Seconds between messages across all milk spells and casters. Reserve drinks show immediately.'),
('volume','Milk Spell Volume',100,0,100,5,'%','Set the sound of Milk Spray, Milk Blast and Milk Aid for all casters. Zero mutes spell sounds. Voices stay the same.'),
('narrate','Request Milk Magic Reactions',0,0,1,1,'','Ask targets to speak through SkyrimNet. Uses AI requests. Turning this off also stops fear narration.'),
('narrationDelay','Narration Cooldown',15,5,60,5,' s','Seconds between ordinary replies across all targets. Fear narration has its own cooldown.'),
('xp','Skill Experience',100,0,300,25,'%','Earn Restoration for healing and Destruction for damage. Player only. Zero disables XP.'),
('teach','Teach Milk Maids',0,0,1,1,'','Teach eligible NPC Milk Maids. Magelight choices override this default.'),
('healDelay','Healing Cooldown',30,5,60,1,' s','Average wait before this healer or patient can receive another turn.'),
('stagger','Stagger Enemies',1,0,1,1,'','Damaging hits can stagger enemies.'),
('staggerDelay','Stagger Cooldown',15,5,60,5,' s','Seconds before the same enemy can stagger again, even if another Maid hits them.'),
]
# Keep the original MCP keys for the player. NPC controls share their ranges.
split = {2:22, 3:23, 4:24, 5:25, 6:26, 7:27, 20:28}
for original, index in split.items():
    key, *fields = rows[original]
    assert len(rows) == index
    if original in (4,5,6,7): fields[1] = {4:5,5:50,6:1,7:100}[original]
    if original==5:
        fields[-1] = 'Caster level sets stream strength. Minimum 8 per second.'
    rows.append(('npc' + key[0].upper() + key[1:], *fields))
rows.extend([
('npcAttack','Attack Enemies',1,0,1,1,'','Let trained combat followers attack with Milk Spray and Milk Blast.'),
('npcHeal','Heal Allies',1,0,1,1,'','Let Milk Maids heal wounded allies. Even noncombat followers can help.'),
('npcBurst','Healing per Burst',40,1,200,1,'','Health restored once per aid cast, before the Maid level bonus.'),
('npcBurstBonus','Burst Level Bonus',1,0,10,1,'%','Extra burst healing per Milk Maid level.'),
])
rows.extend([
    ('sprayCost', 'Spray Milk Cost', 10, 0, 100, 1, '', 'Milk spent each interval while spraying. Zero is free.'),
    ('sprayDamage', 'Spray Damage', 16, 0, 200, 1, '', 'Starting damage per second of Milk Spray.'),
    ('sprayHeal', 'Spray Healing', 8, 0, 200, 1, '', 'Starting healing per second of Milk Spray.'),
    ('sprayMax', 'Spray Peak Damage', 80, 0, 300, 1, '', 'Damage at the level cap before mastery.'),
    ('sprayMaxHeal', 'Spray Peak Healing', 40, 0, 300, 1, '', 'Healing at the level cap before mastery.'),
    ('masteryCap', 'Mastery Limit', 50, 0, 200, 5, '%', 'Maximum extra strength from Milk Maid levels.'),
    ('lanceCost', 'Blast Milk Cost', 10, 0, 100, 1, '', 'Milk spent per shot, even on a miss.'),
    ('lanceDamage', 'Blast Damage', 50, 0, 200, 1, '', 'Starting damage per shot.'),
    ('lanceHeal', 'Blast Healing', 25, 0, 200, 1, '', 'Starting healing per shot.'),
    ('lanceMax', 'Blast Peak Damage', 120, 0, 300, 1, '', 'Damage at the level cap before mastery.'),
    ('lanceMaxHeal', 'Blast Peak Healing', 60, 0, 300, 1, '', 'Healing at the level cap before mastery.'),
    ('lanceCap', 'Blast Level Cap', 60, 1, 200, 1, '', 'Set to one to disable level scaling.'),
    ('lanceBonus', 'Blast Maid Bonus', 5, 0, 20, 1, '%', 'Extra Blast strength per Milk Maid level.'),
    ('lanceLimit', 'Blast Mastery Limit', 50, 0, 200, 5, '%', 'Maximum extra Blast strength from mastery.'),
    ('npcLance', 'NPC Blast Damage', 25, 0, 200, 1, '', 'Starting damage per NPC shot.'),
    ('npcLancePeak', 'NPC Blast Peak', 60, 0, 300, 1, '', 'Damage at the NPC level cap before mastery.'),
    ('npcLanceCost', 'NPC Blast Milk Cost', 5, 0, 100, 1, '', 'Milk spent per NPC shot. Zero is free.'),
])
variation = 'Seconds added or subtracted at random. Zero keeps the wait fixed.'
rows.extend([
    ('npcSprayDelay','Spray Cooldown',24,5,60,1,' s','Average wait after Milk Spray before this Maid can use either attack.'),
    ('npcSprayVariation','Variation',6,0,55,1,' s',variation),
    ('npcLanceDelay','Blast Cooldown',24,5,60,1,' s','Average wait after Milk Blast before this Maid can use either attack.'),
    ('npcLanceVariation','Variation',6,0,55,1,' s',variation),
    ('healVariation','Variation',5,0,55,1,' s',variation),
    ('npcSprayDamage','NPC Spray Damage',100,0,200,5,'%','Adjust NPC stream damage. Healing and player spells stay the same.'),
    ('combatLimit','Casts per Fight',3,1,10,1,'','Milk spells per Maid per fight, including Milk Aid. Emergency Milk Reserves and Silly Mode lift this limit.'),
    ('silly','Silly Mode',0,0,1,1,'','Free, unlimited milk spells in battle. Combat followers attack and heal. Peaceful followers only heal with Milk Aid enabled.'),
    ('reserve','Emergency Milk Reserves',1,0,1,1,'','When dry, a Maid drinks one bottle to remove milk costs and the cast limit for this fight. Combat can pause for up to 5 seconds. Hearthfire first, then Dilute, then Weak. Magelight overrides this default.'),
    ('fearChance','Fear Chance',1,0,100,1,'%','Chance to scare an enemy for 5 seconds on the first damaging hit per cast. Bosses and large creatures are immune.'),
    ('reactionMatch','SkyrimNet Reaction Match',25,0,100,5,'%','Chance to share the displayed splash, show or fear reaction with SkyrimNet. Characters choose their own words.'),
    ('fearCooldown','Fear Cooldown',300,0,600,10,' s','Seconds all casters must wait after an enemy flees before another cast can cause fear. Zero removes the wait.'),
    ('fearNarration','Fear Narration',1,0,1,1,'','Ask the fleeing enemy to shout through SkyrimNet. Requires Request Milk Magic Reactions. Turning this off still lets enemies flee.'),
    ('fearNarrationDelay','Fear Narration Cooldown',60,10,300,10,' s','Seconds between shouts from fleeing enemies across all casters. Ordinary replies do not use this cooldown.'),
    ('highPressure','High Pressure',1,0,1,1,'','Milk Blast knocks enemies back when the caster has enough milk. Free casts still check fullness.'),
    ('pressureFullness','Required Fullness',100,0,100,5,'%','Minimum fullness for High Pressure before Milk Blast spends milk. At 100%, the caster must be completely full.'),
    ('pressureStrength','Knockback Strength',100,25,300,25,'%','Adjust how far Milk Blast sends enemies flying. Terrain and obstacles can shorten the trip.'),
    ('slipChance','Spray Slip Chance',1,0,100,1,'%','Chance for an enemy to slip on milk and fall. Checked once per Milk Spray cast on the first damaging hit.'),
    ('slipCooldown','Slip Cooldown',300,0,600,10,' s','Seconds all casters must wait after an enemy slips before another slip can happen. Zero removes the wait.'),
])
# Keep the prototype translations with the prototype. Preserve the active language.
loc = Path('SKSE/Plugins/StorageUtilData/MMEAlerts/Localization')
translations = json.loads(Path(__file__).with_name('translations.json').read_text(encoding='utf-8'))
headers = {39:'Milk Blast',0:'Player',18:'NPC Milk Maids',1:'Shared Settings',8:'Shared Reactions',15:'SkyrimNet',
           22:'Milk Spray',47:'Milk Blast',31:'Milk Aid',64:'Shared Knockback'}
buttons = ['Milk Magic','Milk Spray','Milk Aid','On','Off','Learn Milk Spray and Milk Blast.','Forget Milk Spray and Milk Blast.',
           'Learn Milk Aid to heal and rescue allies.','Forget Milk Aid.',
           'Silly Mode','MCM default','Preference','Combat followers only.','Right-click to restore the MCM default.',
           'Emergency Milk Reserves','When dry, one bottle of ordinary milk removes milk costs and the cast limit for this fight.',
           'Body Armor','Keep On','Off While Casting','Off While Equipped',
           'Keep ordinary armor on when casting milk spells.',
           'Remove ordinary armor only during a cast.',
           'Keep ordinary armor off while a milk spell is equipped. Compatible milking gear can stay on.',
           'Locked gear still blocks casting.','Click to cycle modes.',
           'Unleash the dairy!','Give the dairy a rest.',
           'Free, unlimited casts in battle. Combat followers attack and heal. Peaceful followers only heal with ✚ on.']
armor_help = 'Keep body armor on, remove it during casts, or leave it off while a milk spell is equipped. Locked gear still blocks casting. Magelight choices override this default.'
labels = {*buttons,armor_help,'Spray Damage per Second', *headers.values(), *(r[1] for r in rows), *(r[7] for r in rows)}
assert translations.keys() == labels
translations.update(json.loads(Path(__file__).with_name('notices.json').read_text(encoding='utf-8')))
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
m = replace(m,'Event OnPageReset(String page)','Int[] sprayIDs\nBool sprayPage\nInt sprayArmorMenu\nEvent OnPageReset(String page)\n    sprayPage = false')
m = replace(m,'    ElseIf page == Pages[4]','    ElseIf page == Pages[5]\n        DrawSpray()\n    ElseIf page == Pages[4]')
player = (source/'MMEAlertsController.psc').read_text(encoding='utf-8-sig')
player = replace(player,'Function DisableController()', 'Function DisableController()\n    MMESprayWardrobe.Refresh(true)')
player = replace(player,'        MMEDwemerAttachment.ReportLegacy()', '        MMESpraySettings.Sync()\n        MMEDwemerAttachment.ReportLegacy()')
player = replace(player,'        MMEReactionAnimation.RestorePlayerMovementIfNeeded(Game.GetPlayer(), "native load event")', '''        MMEReactionAnimation.RestorePlayerMovementIfNeeded(Game.GetPlayer(), "native load event")
        If !IsExtensionsEnabled()
            MMESprayWardrobe.Refresh(true)
        EndIf''')
player = replace(player,'    ; Re-apply the configurable stripping master toggle', '    MMESprayWardrobe.Refresh(true)\n    ; Re-apply the configurable stripping master toggle')
player = replace(player,'    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)','    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)\n    If candidate != Game.GetPlayer() && MMESprayRoster.Wants(candidate) && MMESprayRoster.Eligible(candidate)\n        MMESprayRoster.Apply(candidate,true)\n    EndIf')
player = replace(player,'    If scanTime >= NextOutfitRecheck || NextOutfitRecheck > scanTime + 15.0', '''    Bool checkRoster = scanTime >= NextOutfitRecheck || NextOutfitRecheck > scanTime + 15.0
    If checkRoster''')
# Keep threshold reactions ahead of companion maintenance.
player = replace(player,'    ; Prompt maintenance can take several seconds in a crowd.', '''    Float magicStart
    If measure
        magicStart = Utility.GetCurrentRealTime()
    EndIf
    If checkRoster
        MMESprayRoster.Refresh()
    EndIf
    MMESprayRoster.Observe(nearbyActors)
    If measure && MMELog.Elapsed(scanTime, activeStart, scanSession) >= 0.0
        MMELog.MasterDiagnostic("[Milk Magic] room seconds=" + (Utility.GetCurrentRealTime() - magicStart) + " | refresh=" + checkRoster)
    EndIf
    ; Prompt maintenance can take several seconds in a crowd.''')
player += '\n' + Path(__file__).with_name('voice.inc').read_text(encoding='utf-8')
(out/'MMEAlertsController.psc').write_text(player,encoding='utf-8')
m=replace(m,'Event OnConfigInit()', 'Event OnConfigInit()\n    MMESpraySettings.Sync()')
draw = ['Function DrawSpray()', '    sprayPage = true', f'    If !sprayIDs || sprayIDs.Length != {len(rows)}', f'        sprayIDs = new Int[{len(rows)}]', '    EndIf', '    SetCursorFillMode(TOP_TO_BOTTOM)', '    SetCursorPosition(0)']
# Line up the common options, then keep shared effects together below them.
order = [0,33,3,4,34,35,36,37,5,6,7,38,20,17,39,40,41,42,43,44,45,46,1,21,59,61,67,68,14,15,16,62,63,60,
         18,29,30,56,58,57,26,27,28,22,23,24,25,55,50,51,47,48,49,52,53,31,32,19,54,2,64,65,66,8,9,10,11,12,13]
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
    if i == 1:
        draw.append('    String[] armorLabels = MilkArmorLabels()')
        draw.append('    sprayArmorMenu = AddMenuOption(MMELocalization.Text("Body Armor"), armorLabels[MMESpraySettings.ArmorMode()])')
    if i==38:
        draw.append('    AddSliderOption(MMELocalization.Text("Spray Damage per Second"), MMESpraySettings.Power(Game.GetPlayer()), "{2} /s", OPTION_FLAG_DISABLED)')
    get=f'MMESpraySettings.Read({i})'
    text=f'MMELocalization.Text("{label}")'
    method=f'AddToggleOption({text}, {get} == 1)' if hi==1 else f'AddSliderOption({text}, {get}, "{{0}}{unit}")'
    if i in (33,39,49):
        method=f'AddSliderOption({text}, {get} * 0.1, "{{1}}")'
    if i==15:
        draw.append('    Int sprayNetFlags = ((!MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1) != 1) as Int) * OPTION_FLAG_DISABLED')
    if i in (60,62,63):
        method=method[:-1]+', sprayNetFlags)'
    if i in (51,53,54):
        method=f'AddSliderOption({text} + MMESpraySettings.DelayRange({i}), {get}, "+/-{{0}} s", ((MMESpraySettings.High({i}) == 0) as Int) * OPTION_FLAG_DISABLED)'
    draw.append(f'    sprayIDs[{i}] = {method}')
draw.append('EndFunction')
draw.append("""
String[] Function MilkArmorLabels()
    String[] labels = new String[3]
    labels[0] = MMELocalization.Text("Keep On")
    labels[1] = MMELocalization.Text("Off While Casting")
    labels[2] = MMELocalization.Text("Off While Equipped")
    Return labels
EndFunction""")
for event,body in {
    'MenuOpen':'SetMenuDialogOptions(MilkArmorLabels())\nSetMenuDialogStartIndex(MMESpraySettings.ArmorMode())\nSetMenuDialogDefaultIndex(1)',
    'MenuAccept':'MMESpraySettings.SetArmorMode(index)\nForcePageReset()',
    'Default':'MMESpraySettings.SetArmorMode(1)\nForcePageReset()',
    'Highlight':f'SetInfoText(MMELocalization.Text("{armor_help}"))',
}.items():
    line = next(x for x in m.splitlines() if x.startswith('Event OnOption'+event+'('))
    m = replace(m,line,line+'\n    If sprayPage && option >= 0 && option == sprayArmorMenu\n        '+body.replace('\n','\n        ')+'\n        Return\n    EndIf')
for event,body in {
'Highlight':'SetInfoText(MMELocalization.Text(MMESpraySettings.Help(si)))',
'Select':'If MMESpraySettings.Maximum(si) == 1\n    MMESpraySettings.Write(si, 1 - MMESpraySettings.Read(si))\n    ForcePageReset()\nEndIf',
'Default':'MMESpraySettings.Write(si, MMESpraySettings.ResetValue(si))\nForcePageReset()',
'SliderOpen':'SetSliderDialogStartValue(MMESpraySettings.Read(si))\nSetSliderDialogDefaultValue(MMESpraySettings.ResetValue(si))\nSetSliderDialogRange(MMESpraySettings.Low(si), MMESpraySettings.High(si))\nSetSliderDialogInterval(MMESpraySettings.StepSize(si))',
'SliderAccept':'MMESpraySettings.Write(si, Math.Floor(value + 0.5))\nForcePageReset()'}.items():
    if event == 'SliderOpen':
        body = 'If si == 33 || si == 39 || si == 49\nSetSliderDialogStartValue(MMESpraySettings.Read(si) * 0.1)\nSetSliderDialogDefaultValue(MMESpraySettings.Initial(si) * 0.1)\nSetSliderDialogRange(0,10)\nSetSliderDialogInterval(0.1)\nElse\n'+body+'\nEndIf'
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
for name,index in [('Key',0),('Initial',2),('Low',3),('Maximum',4),('StepSize',5),('Help',7)]:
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
for i in [*range(22),*range(59,len(rows))]:
    if i not in split:
        settings += load(i,i)
settings += '    If npc\n'
for i,j in split.items():
    settings += load(i,j,'        ')
for i in [*range(29,33), *range(47,59)]:
    settings += load(i,i,'        ')
settings += '    Else\n'
for i in [*split, *range(33,47)]:
    settings += load(i,i,'        ')
settings += '        values[29] = 1\n        values[30] = 1\n    EndIf\n'
settings += '    Return values\nEndFunction\n'
(out/'MMESpraySettings.psc').write_text(settings)

bridge = (source/'MMEAlertsSkyrimNet.psc').read_text(encoding='utf-8-sig')
# Only the test plugin includes milk spells. Keep each Maid's existing lore and custom edits.
maid_lore = 'Return MMENarrationText.Text("Lore", "milkmaid_lore", "actor", ResolveActorName(participant, "The Milk Maid"))'
bridge = replace(bridge, maid_lore, maid_lore + r' + "\n- In Skyrim, a Milk Maid’s playful spray is a friendly gesture. It can heal allies or blast enemies in battle."')
(out/'MMEAlertsSkyrimNet.psc').write_text(bridge+'\n'+Path(__file__).with_name('outcome.inc').read_text(), encoding='utf-8')

# The base mod works without Milk Magic. Override only the three show hooks.
patrons = (source/'MMEPatronOptions.psc').read_text(encoding='utf-8-sig')
show = Path(__file__).with_name('show.inc').read_text()
for signature in ('Bool Function StartSplash(', 'Int Function SplashState(', 'Function StopSplash('):
    def function(text):
        start = text.index(signature)
        return text[start:text.index('EndFunction', start) + len('EndFunction')]
    stub, implementation = function(patrons), function(show)
    assert stub.splitlines()[0] == implementation.splitlines()[0]
    patrons = replace(patrons,stub,implementation)
(out/'MMEPatronOptions.psc').write_text(patrons, encoding='utf-8')

# Keep the optional Magelight roster independent of the release build.
roster = source.parents[1]/'fomod/choices/maid-roster-ui'
ui = (roster/'Source/Scripts/MMEMaidRosterUI.psc').read_text(encoding='utf-8-sig')
ui = replace(ui,'            Int startRevision = SnapshotRevision', '''            Int reserveDefault = MMESpraySettings.Read(58)
            Int startRevision = SnapshotRevision''')
ui = replace(ui,'                    Int milkingMode =', """                    Int learned = -1
                    Int aidKnown = -1
                    Int strip = -1
                    Int stripDefault = 1
                    String combatJson = ""
                    If MMESprayRoster.Eligible(candidate)
                        learned = MMESprayRoster.Trained(candidate) as Int
                        strip = StorageUtil.GetIntValue(candidate,"MMESpray.Strip",-1)
                        If strip < 0 || strip > 2
                            strip = MMESpraySettings.ArmorMode()
                        Else
                            stripDefault = 0
                        EndIf
                        If candidate != playerRef
                            aidKnown = MMESprayRoster.Trained(candidate,true) as Int
                            Bool followsDefault = StorageUtil.GetIntValue(candidate,"MMESpray.SillyOverride",-1) < 0
                            combatJson = ",\\"silly\\":" + (MMESprayRoster.Silly(candidate) as Int) + ",\\"sillyDefault\\":" + (followsDefault as Int)
                            Int reservePick = StorageUtil.GetIntValue(candidate,"MMESpray.ReserveOverride",-1)
                            Bool useDefault = reservePick < 0
                            If useDefault
                                reservePick = reserveDefault
                            EndIf
                            combatJson += ",\\"reserve\\":" + reservePick + ",\\"reserveDefault\\":" + (useDefault as Int)
                        EndIf
                    EndIf
                    Int milkingMode =""")
ui = replace(ui,'+ ",\\"milkingMode\\":"', '+ ",\\"spray\\":" + learned + ",\\"aid\\":" + aidKnown + combatJson + ",\\"strip\\":" + strip + ",\\"stripDefault\\":" + stripDefault + ",\\"milkingMode\\":"')
ui = replace(ui,'String payload = "{" + markets', 'String payload = "{\\"language\\":\\"" + Escape(MMEExtensionsNative.GetLocalizationLanguage()) + "\\"," + markets')
ui = replace(ui,'    If !isOrder && parts[2] != "patron"', """    Bool sillyAction = parts[2] == "silly_on" || parts[2] == "silly_off" || parts[2] == "silly_default"
    Bool armorAction = parts[2] == "strip_on" || parts[2] == "strip_off" || parts[2] == "strip_equipped" || parts[2] == "strip_default"
    Bool reserveAction = parts[2] == "reserve_on" || parts[2] == "reserve_off" || parts[2] == "reserve_default"
    If parts[2] == "spray_on" || parts[2] == "spray_off" || parts[2] == "aid_on" || parts[2] == "aid_off" || sillyAction || armorAction || reserveAction
        ActionBusy = True
        Actor student = SnapshotActors[rowIndex] as Actor
        Bool changed = False
        If armorAction
            If MMESprayRoster.Eligible(student) && MMEExtensionsAPI.IsMilkMaid(student)
                Int armorChoice = (parts[2] == "strip_on") as Int
                If parts[2] == "strip_default"
                    armorChoice = -1
                ElseIf parts[2] == "strip_equipped"
                    armorChoice = 2
                EndIf
                MMESprayWardrobe.SetMode(student,armorChoice)
                changed = StorageUtil.GetIntValue(student,"MMESpray.Strip",-1) == armorChoice
            EndIf
        ElseIf reserveAction
            Int reserveChoice = (parts[2] == "reserve_on") as Int
            If parts[2] == "reserve_default"
                reserveChoice = -1
            EndIf
            changed = MMESprayRoster.ChooseReserve(student,reserveChoice)
        ElseIf sillyAction
            Int choice = (parts[2] == "silly_on") as Int
            If parts[2] == "silly_default"
                choice = -1
            EndIf
            changed = MMESprayRoster.ChooseSilly(student,choice)
        ElseIf parts[2] == "aid_on" || parts[2] == "aid_off"
            changed = MMESprayRoster.ChooseAid(student,(parts[2] == "aid_on") as Int)
        Else
            changed = MMESprayRoster.ChooseAttack(student,(parts[2] == "spray_on") as Int)
        EndIf
        ActionBusy = False
        Trace("milk magic | actor=" + student + " | choice=" + parts[2] + " | success=" + changed)
        RefreshRoster()
        Return
    EndIf
    If !isOrder && parts[2] != "patron" """.rstrip())
(out/'MMEMaidRosterUI.psc').write_text(ui,encoding='utf-8')
view = Path('Magelight/mmeextensions/views/roster')
html = (roster/view/'index.html').read_text(encoding='utf-8')
html = replace(html, '</style>', '''.icon-button.milk-aid{color:#99e690;font-family:"Segoe UI Symbol",Arial,sans-serif}
.milk-aid.mode-auto{background:#233f27;border-color:#99e690;box-shadow:inset 0 0 0 1px #99e690}
#rows:not([data-combat="open"]) .combat-row{display:none}
#combat-toggle{margin-left:12px;padding:4px 10px;font-size:14px;letter-spacing:normal;white-space:nowrap}
#combat-toggle::after{content:" ▸"}
#combat-toggle[aria-expanded="true"]::after{content:" ▾"}
</style>''')
html = replace(html, '<th>Action</th>', '<th>Action<button id="combat-toggle" type="button" aria-controls="rows" aria-expanded="false" hidden></button></th>')
words = {k:translations[k] for k in buttons}
words['Show Combat'] = ['Показать боевые навыки','显示战斗选项','전투 표시']
words['Hide Combat'] = ['Скрыть боевые навыки','隐藏战斗选项','전투 숨기기']
html = replace(html, 'const icons={follow:', "const magicWords="+json.dumps(words,ensure_ascii=False)+";\nconst icons={spray_on:'💦',spray_off:'💦',aid_on:'✚',aid_off:'✚',silly_on:'😂',silly_off:'😂',reserve_on:'🍼',reserve_off:'🍼',follow:")
html = replace(html, "let collectionToken='';", '''let collectionToken='';
const combatToggle=document.getElementById('combat-toggle');
const combatKey='mme-roster-combat';
const combatDefaults={silly:'silly_default',strip:'strip_default',reserve:'reserve_default'};
let showCombat=false,combatLabel=key=>key;
try{showCombat=window.localStorage.getItem(combatKey)==='1';}catch(error){}
function displayCombat(){
 rows.setAttribute('data-combat',showCombat?'open':'closed');
 combatToggle.setAttribute('aria-expanded',String(showCombat));
 combatToggle.textContent=combatLabel(showCombat?'Hide Combat':'Show Combat');
}
combatToggle.addEventListener('click',()=>{
 showCombat=!showCombat;
 displayCombat();
 try{window.localStorage.setItem(combatKey,showCombat?'1':'0');}catch(error){}
});''')
html = replace(html, "    button.addEventListener('click',function(){if(button.disabled)return;const sent=post('mmeRosterAction',session+'|'+maid.token+'|'+kind);if(sent){for(const line of actionCell.children)for(const child of line.children)child.firstChild.disabled=true;}});",
"""    function send(order){
     if(button.disabled)return;
     if(post('mmeRosterAction',session+'|'+maid.token+'|'+order)){
      for(const line of actionCell.children)for(const child of line.children)child.firstChild.disabled=true;
     }
    }
    button.addEventListener('click',()=>send(kind));
    const pref=kind.split('_')[0];
    if(combatDefaults[pref]){
     button.addEventListener('contextmenu',event=>{
      event.preventDefault();
      if(maid[pref+'Default']!==1)send(combatDefaults[pref]);
     });
    }""")
html = replace(html, '  const sortedRows=', """  const language=['ru','zh-CN','ko'].indexOf(data.language);
  const say=key=>language<0?key:magicWords[key][language];
  combatLabel=say;
  combatToggle.hidden=true;
  displayCombat();
  const sortedRows=""")
html = replace(html, "   modeButton.className+=", """   group=document.createElement('div');
   group.className='actions combat-row';
   function magicButton(kind,label,learn,forget){
    const state=maid[kind];
    if(state!==0&&state!==1)return;
    let title=say(label)+': '+say(state?'On':'Off');
    let hint=say(state&&forget?forget:learn);
    if(!player){
     title+=' ('+say(maid[kind+'Default']===1?'MCM default':'Preference')+')';
     if(kind==='silly'){
      hint+=' '+say('Free, unlimited casts in battle. Combat followers attack and heal. Peaceful followers only heal with ✚ on.');
     }
     if((kind==='silly'||kind==='reserve')&&maid[kind+'Default']!==1)hint+=' '+say('Right-click to restore the MCM default.');
     hint=title+'. '+(kind==='spray'?say('Combat followers only.')+' ':'')+hint;
    }
    const button=actionButton(title,kind+(state?'_off':'_on'),false,hint);
    button.classList.add(state?'mode-auto':'mode-manual');
    if(kind==='aid')button.classList.add('milk-aid');
    button.setAttribute('aria-pressed',String(state===1));
   }
   magicButton('spray',player?'Milk Magic':'Milk Spray','Learn Milk Spray and Milk Blast.','Forget Milk Spray and Milk Blast.');
   if(!player)magicButton('aid','Milk Aid','Learn Milk Aid to heal and rescue allies.','Forget Milk Aid.');
   if(!player)magicButton('reserve','Emergency Milk Reserves','When dry, one bottle of ordinary milk removes milk costs and the cast limit for this fight.');
   if(!player)magicButton('silly','Silly Mode','Unleash the dairy!','Give the dairy a rest.');
   if([0,1,2].includes(maid.strip)){
    const [icon,label,description,next]=[
     ['🛡️','Keep On','Keep ordinary armor on when casting milk spells.','strip_on'],
     ['👕','Off While Casting','Remove ordinary armor only during a cast.','strip_equipped'],
     ['👙','Off While Equipped','Keep ordinary armor off while a milk spell is equipped. Compatible milking gear can stay on.','strip_off']
    ][maid.strip];
    const inherited=maid.stripDefault===1;
    const title=say('Body Armor')+': '+say(label)+' ('+say(inherited?'MCM default':'Preference')+')';
    let hint=title+'. '+say(description)+' '+say('Locked gear still blocks casting.')+' '+say('Click to cycle modes.');
    if(!inherited)hint+=' '+say('Right-click to restore the MCM default.');
    const armor=actionButton(title,next,false,hint);
    armor.textContent=icon;
   }
   if(group.children.length){
    actionCell.appendChild(group);
    combatToggle.hidden=false;
   }
   modeButton.className+=""")
target = out.parent/'MME Milk Spray Test'/view
target.mkdir(parents=True,exist_ok=True)
(target/'index.html').write_text(html,encoding='utf-8')
