"""Generate the Milk Magic SkyUI layer and MCP settings from the same table."""
from pathlib import Path
import json
import sys

out = Path(sys.argv[1])
layer = Path(sys.argv[2]) if len(sys.argv) > 2 else out.parent/'MME Milk Spray Test'
source = Path(__file__).resolve().parents[2]/'Source/Scripts'
# key, label, default, minimum, maximum, step, display suffix, help
damage_help = 'Starting damage at character level 1, before Milk Maid bonuses.'
healing_help = 'Starting health restored at character level 1, before Milk Maid bonuses.'
maid_help = 'Increases spell strength by a percentage per Milk Maid level. Your own natural enchantment!'
rows = [
('enabled','Learn Milk Magic',1,0,1,1,'','Learn or forget Milk Spray and Milk Jet. Cast with either hand or both.'),
('range','Stream Range',100,50,200,25,'%','Set the reach of Milk Spray, Milk Aid and Milk Shows.'),
('milk','Milk Cost',1,0,10,1,'','Milk spent per interval. Zero makes milk optional.'),
('period','Milk Cost Interval',5,1,30,1,' seconds','Milk drains gradually over this interval. Short casts count too.'),
('stamina','Stamina per Second',10,0,50,1,'','Stamina used per hand each second. Zero disables the cost.'),
('level','Level Multiplier',100,0,200,5,'%','Scale the damage and healing gained from levels. Zero keeps base strength.'),
('bonus','Maid Level Bonus',5,0,10,1,'%','Extra stream strength per Milk Maid level.'),
('cap','Level Cap',60,1,200,1,'','Caster levels above this limit give no extra strength.'),
('flinch','Friendly Stagger',1,0,1,1,'','Stagger friendly targets outside combat. Both spells share the cooldown.'),
('sound','Reaction Sounds',1,0,1,1,'','Play a fitting voice reaction. Respects the main sound switch.'),
('interval','Reaction Interval',2,1,15,1,' seconds','Seconds between sounds and arousal gains for each person.'),
('arousal','Arousal per Reaction',20,0,100,1,'','Arousal gained per reaction with a supported mod. Zero disables it.'),
('notify','Milk Spell Notifications',1,0,1,1,'','Show playful messages for milk spell hits, healing, rescues and reserve drinks.'),
('cooldown','Notification Cooldown',10,5,300,5,' seconds','Shared by all casters. Fear, slips, knockbacks and reserve drinks can appear sooner.'),
('volume','Milk Spell Volume',100,0,100,5,'%','Set the sound of Milk Spray, Milk Jet and Milk Aid for all casters. Zero mutes spell sounds. Voices stay the same.'),
('narrate','Request Milk Magic Reactions',0,0,1,1,'','Ask targets to speak through SkyrimNet. Uses AI requests. Turning this off also stops fear narration.'),
('narrationDelay','Narration Cooldown',300,5,300,5,' seconds','Minimum time between requests across all casters. Fear takes priority.'),
('xp','Skill Experience',100,0,300,25,'%','Earn Restoration for healing and Destruction for damage. Player only. Zero disables XP.'),
('teach','NPCs Learn Milk Magic',0,0,1,1,'','Teach eligible NPC Milk Maids. Magelight choices override this default.'),
('healDelay','Base Cooldown',30,5,60,1,' seconds','Average wait before this healer or patient can receive another turn.'),
('stagger','Player Staggers Enemies',1,0,1,1,'','Damaging hits can stagger enemies.'),
('staggerDelay','Stagger Cooldown',60,5,60,5,' seconds','Seconds before the same enemy can stagger again, even if another Maid hits them.'),
]
# Keep the original MCP keys for the player. NPC controls share their ranges.
split = {2:22, 3:23, 4:24, 5:25, 6:26, 7:27, 20:28}
for original, index in split.items():
    key, *fields = rows[original]
    assert len(rows) == index
    if original in (4,5,6,7): fields[1] = {4:5,5:50,6:1,7:60}[original]
    if original==20: fields[0] = 'NPCs Stagger Enemies'
    if original==4: fields[-1] = 'Stamina spent each second. Zero disables the cost.'
    if original==5:
        fields[-1] = 'Caster level sets stream strength. Minimum 8 per second.'
    rows.append(('npc' + key[0].upper() + key[1:], *fields))
rows.extend([
('npcAttack','Attack Enemies',1,0,1,1,'','Let trained combat followers attack with Milk Spray and Milk Jet.'),
('npcHeal','Heal Allies',1,0,1,1,'','Let Milk Maids heal wounded allies. Even noncombat followers can help.'),
('npcBurst','Base Healing',40,1,200,1,'','Health restored once per aid cast, before the Maid level bonus.'),
('npcBurstBonus','Milk Maid Level Bonus',1,0,10,1,'%','Extra burst healing per Milk Maid level.'),
])
rows.extend([
    ('sprayCost', 'Milk Cost', 10, 0, 100, 1, '', 'Milk used per hand each interval. Zero is free.'),
    ('sprayDamage', 'Base Damage', 8, 0, 200, 1, '', damage_help),
    ('sprayHeal', 'Base Healing', 8, 0, 200, 1, '', healing_help),
    ('sprayMax', 'Spray Peak Damage', 80, 0, 300, 1, '', 'Damage at the level cap before mastery.'),
    ('sprayMaxHeal', 'Spray Peak Healing', 40, 0, 300, 1, '', 'Healing at the level cap before mastery.'),
    ('masteryCap', 'Mastery Limit', 50, 0, 200, 5, '%', 'Maximum extra strength from Milk Maid levels.'),
    ('lanceCost', 'Milk Cost', 10, 0, 100, 1, '', 'Each hand spends milk per shot, even on a miss.'),
    ('lanceDamage', 'Base Damage', 20, 0, 200, 1, '', damage_help),
    ('lanceHeal', 'Base Healing', 20, 0, 200, 1, '', healing_help),
    ('lanceMax', 'Jet Peak Damage', 120, 0, 300, 1, '', 'Damage at the level cap before mastery.'),
    ('lanceMaxHeal', 'Jet Peak Healing', 60, 0, 300, 1, '', 'Healing at the level cap before mastery.'),
    ('lanceCap', 'Jet Level Cap', 60, 1, 200, 1, '', 'Set to one to disable level scaling.'),
    ('lanceBonus', 'Jet Maid Bonus', 5, 0, 20, 1, '%', 'Extra Jet strength per Milk Maid level.'),
    ('lanceLimit', 'Jet Mastery Limit', 50, 0, 200, 5, '%', 'Maximum extra Jet strength from mastery.'),
    ('npcLance', 'Base Damage', 10, 0, 200, 1, '', damage_help),
    ('npcLancePeak', 'NPC Jet Peak', 60, 0, 300, 1, '', 'Damage at the NPC level cap before mastery.'),
    ('npcLanceCost', 'Milk Cost', 3, 0, 100, 1, '', 'Milk spent per NPC shot. Zero is free.'),
])
variation = 'Seconds added or subtracted at random. Zero keeps the wait fixed.'
rows.extend([
    ('npcSprayDelay','Base Cooldown',15,5,60,1,' seconds','Average wait after Milk Spray before this Maid can use either attack.'),
    ('npcSprayVariation','Cooldown Variation',5,0,55,1,' seconds',variation),
    ('npcLanceDelay','Base Cooldown',15,5,60,1,' seconds','Average wait after Milk Jet before this Maid can use either attack.'),
    ('npcLanceVariation','Cooldown Variation',5,0,55,1,' seconds',variation),
    ('healVariation','Cooldown Variation',5,0,55,1,' seconds',variation),
    ('npcSprayDamage','NPC Spray Damage',100,0,200,5,'%','Adjust NPC stream damage. Healing and player spells stay the same.'),
    ('combatLimit','Ammo',6,1,20,1,'','Casts per Maid per fight. Each Jet shot, Spray or Milk Aid cast uses one.'),
    ('silly','Silly Mode',0,0,1,1,'','Skip milk, stamina, Ammo and ordinary spell cooldowns in combat. Peaceful followers only heal with Milk Aid enabled.'),
    ('reserve','NPC Reserves',1,0,1,1,'','When dry, a Maid can drink one bottle per fight to temporarily ignore milk costs and Ammo. Magelight overrides this default.'),
    ('fearChance','Fear Chance',1,0,100,1,'%','Chance to scare an enemy on the first damaging hit per cast. Bosses and large creatures are immune.'),
    ('reactionMatch','SkyrimNet Reaction Match',25,0,100,5,'%','Chance to share the displayed splash, show or fear reaction with SkyrimNet. Characters choose their own words.'),
    ('fearCooldown','Fear Cooldown',300,0,600,10,' seconds','Seconds all casters must wait after an enemy flees before another cast can cause fear. Zero removes the wait.'),
    ('fearNarration','Fear Narration',1,0,1,1,'','Ask the fleeing enemy to shout through SkyrimNet. Requires Request Milk Magic Reactions. Turning this off still lets enemies flee.'),
    ('fearNarrationDelay','Fear Narration Cooldown',60,10,300,10,' seconds','Time between fear reactions across all casters.'),
    ('highPressure','High Pressure',1,0,1,1,'','Milk Jet knocks enemies back when the caster has enough milk. Free casts still check fullness.'),
    ('pressureFullness','Required Fullness',100,0,100,5,'%','Minimum fullness for High Pressure before Milk Jet spends milk. At 100%, the caster must be completely full.'),
    ('pressureStrength','Knockback Strength',100,25,300,25,'%','At 100%, even the Greybeards would be impressed! Terrain and obstacles can shorten the flight.'),
    ('slipChance','Spray Slip Chance',1,0,100,1,'%','Chance for an enemy to slip on milk and fall. Checked once per Milk Spray cast on the first damaging hit.'),
    ('slipCooldown','Slip Cooldown',300,0,600,10,' seconds','Seconds all casters must wait after an enemy slips before another slip can happen. Zero removes the wait.'),
])
# New controls are appended so earlier saves, Magelight and MCP retain their keys.
rows.extend([
    ('knockCooldown','Knockback Cooldown',60,0,300,5,' seconds','Time before any caster can launch the same target again. Zero removes the wait.'),
    ('reserveDuration','Reserve Duration',30,5,300,5,' seconds','How long Emergency Milk Reserves last for players and NPCs. Stamina costs still apply.'),
    ('rescueCooldown','Rescue Cooldown',300,0,600,5,' seconds','Time before any healer can rescue the same downed ally again. Zero removes the wait.'),
    ('npcSprayBase','Base Damage',4,0,200,1,'',damage_help),
    ('npcAidCost','Milk Cost',3,0,100,1,'','Milk used by Milk Aid. It shares the NPC stream interval and stamina cost.'),
])
for spell,rate in [('spray',40),('blast',70),('npcSpray',20),('npcBlast',35)]:
    effect = 'damage' if spell.startswith('npc') else 'damage and healing'
    power_help = f'Adds a fixed amount of {effect} per character level. Think of it as upgrading from Novice to Master spells.'
    rows.extend([
        (spell+'CharacterPower','Power per Character Level',rate,0,200,5,'',power_help),
        (spell+'MaidBonus','Milk Maid Level Bonus',50,0,200,5,'%',maid_help),
    ])
rows.extend([
    ('npcSprayCost','Milk Cost',3,0,100,1,'','Milk spent each interval while spraying. Zero is free.'),
    ('playerReserve','Player Reserves',1,0,1,1,'','Drink milk in combat to cast without spending milk for a short time.'),
    ('fearDuration','Fear Duration',5,1,30,1,' seconds','How long a frightened enemy flees. Applies to new hits from any caster.'),
    ('narrationChance','Narration Chance',50,0,100,5,'%','Chance to request a SkyrimNet reaction after the cooldown. Fear skips this roll but still needs narration enabled and both cooldowns clear.'),
    ('healThreshold','Healing Threshold',50,5,100,5,'%','Use Milk Aid at or below this health percentage. Rescue downed allies first, then help the most injured ally.'),
    ('cuirassEfficiency','Cuirass Efficiency',75,0,100,5,'%','Reduces milk consumption while wearing a Milking Cuirass or milking attachments. Why waste a perfectly good plumbing system?'),
    ('blastSpeed','Jet Speed',2500,100,5000,100,'','Projectile speed for you and NPCs in units per second. Firebolt travels at 2,500.'),
    ('ammoMode','Ammo Mode',3,0,4,1,'','Conservative requires both Ammo and Milk Budget. Progressive allows either. Unlimited ignores both. Milk costs and cooldowns still apply.'),
    ('milkBudget','Milk Budget',25,0,100,5,'%','Milk each Maid can spend per fight as a percentage of her maximum. Discounts stretch the budget. Set to 0% to turn it off.'),
    ('npcJetInterval','Shot Interval',2,1,8,1,'','Time between NPC Jet shots in both modes. Lower values fire faster. Jet Speed controls how fast each shot travels.'),
])
# Left and right entries share a row. The menu always fits in SkyUI's 128 slots.
sections = [
    ('General','NPC Combat',[
        (0,18), ('armor',29), (87,30), (17,89), (14,56), (12,90), (13,57)]),
    ('Milk Spray - Player','Milk Spray - NPCs',[
        (34,72), (74,78), (75,79), (33,82), (3,23), (4,24),
        (35,50), ('sprayPower',51), ('sprayHeal',1), (67,68)]),
    ('Milk Jet - Player','Milk Jet - NPCs',[
        (40,47), (76,80), (77,81), (39,49), (41,52),
        ('blastPower',53), ('blastHeal',91), (None,88), (64,65), (66,69)]),
    ('Healing','Emergency Milk Reserves',[
        (86,83), (31,58), (32,70), (73,None), (19,None), (54,None), (71,None)]),
    ('Stagger','Fear',[(20,59), (28,84), (21,61), (8,62), (None,63)]),
    ('Friendly Reactions','SkyrimNet',[(9,15), (10,85), (11,16), (None,60)]),
]
damage_preview = 'Damage based on your current character level, Milk Maid level and settings. Shown for one hand.'
healing_preview = 'Healing based on your current character level, Milk Maid level and settings. Shown for one hand.'
previews = {'sprayPower':('Estimated Damage per Second',damage_preview),
            'sprayHeal':('Estimated Healing per Second',healing_preview),
            'blastPower':('Estimated Damage per Shot',damage_preview),
            'blastHeal':('Estimated Healing per Shot',healing_preview)}
legacy = {2,5,6,7,22,25,26,27,36,37,38,42,43,44,45,46,48,55}
assert len(rows)==92 and len({row[0] for row in rows})==len(rows)
# Keep spell translations with Milk Magic. Preserve the active language.
loc = Path('SKSE/Plugins/StorageUtilData/MMEAlerts/Localization')
translations = json.loads(Path(__file__).with_name('translations.json').read_text(encoding='utf-8'))
buttons = ['Milk Magic','Offensive Milk Magic','Milk Aid','On','Off','Learn Milk Spray and Milk Jet.','Forget Milk Spray and Milk Jet.',
           'Learn Milk Aid to heal and rescue allies.','Forget Milk Aid.',
           'Silly Mode','MCM default','Preference','Combat followers only.','Right-click to restore the MCM default.',
           'Emergency Milk Reserves','When dry, drink one bottle of ordinary milk per fight to temporarily ignore milk costs and Ammo.',
           'Ammo','Use the MCM Ammo Mode. Turn off to ignore Ammo and Milk Budget for this Maid.',
           'Show Milk Spells','Hide Milk Spells','Show or hide Milk Spell controls without changing anyone’s abilities.',
           'Body Armor','Keep On','Off While Casting','Off While Equipped',
           'Keep ordinary armor on when casting milk spells.',
           'Remove ordinary armor only during a cast.',
           'Keep ordinary armor off while a milk spell is equipped. Compatible milking gear can stay on.',
           'Locked gear still blocks casting.','Click to cycle modes.',
           'Unleash the dairy!','Give the dairy a rest.',
           'Free, unlimited casts in battle. Combat followers attack and heal. Peaceful followers only heal with ✚ on.']
armor_help = 'Keep body armor on, remove it during casts, or leave it off while a milk spell is equipped. Locked gear still blocks casting. Magelight choices override this default.'
time_format = '{0} seconds'
shot_format = '{2} seconds'
variation_format = '+/- {0} seconds'
ammo_modes = ['Conservative', 'Progressive', 'Ammo Only', 'Budget Only', 'Unlimited']
labels = {*ammo_modes,*buttons,armor_help,time_format,shot_format,variation_format,
          *(text for pair in previews.values() for text in pair),
          *(heading for left,right,_ in sections for heading in (left,right)),
          *(r[1] for r in rows), *(r[7] for r in rows)}
assert translations.keys() == labels
translations.update(json.loads(Path(__file__).with_name('notices.json').read_text(encoding='utf-8')))
for col,(language,folder) in enumerate([('ru','russian'),('zh-CN','chinese'),('ko','korean')]):
    base=source.parents[1]/'fomod/choices'/folder/'core'/loc/(language+'.json')
    pack=json.loads(base.read_text(encoding='utf-8'))
    for key,values in translations.items():
        assert len(values)==3 and all(values),key
        pack['strings'].setdefault(key,values[col])
    target=layer/loc/base.name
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
m = replace(m,'    Pages[6] =','    Pages[5] = MMELocalization.Text("Milk Magic")\n    Pages[6] =')
m = replace(m,'Event OnPageReset(String page)','Int[] sprayIDs\nBool sprayPage\nInt sprayArmorMenu\nEvent OnPageReset(String page)\n    sprayPage = false')
m = replace(m,'Event OnConfigClose()', 'Event OnConfigClose()\n    sprayPage = false')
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
player = replace(player,'Float NextOutfitRecheck = 0.0', '''Float NextOutfitRecheck = 0.0
Float NextMagicRepair
Actor[] MagicMembers''')
player = replace(player,'    If scanTime >= NextOutfitRecheck || NextOutfitRecheck > scanTime + 15.0', '''    Bool checkMagic = scanTime >= NextOutfitRecheck || NextOutfitRecheck > scanTime + 15.0
    If checkMagic''')
# Keep threshold reactions ahead of companion maintenance.
player = replace(player,'    ; Prompt maintenance can take several seconds in a crowd.', '''    Float magicStart
    If measure
        magicStart = Utility.GetCurrentRealTime()
    EndIf
    Bool checkRoster = false
    If checkMagic
        ; Training changes apply immediately. Repair outside edits once a minute.
        MilkQUEST magicQuest = MMEState.Milk()
        If magicQuest
            Actor[] members = magicQuest.MilkMaid
            checkRoster = scanTime >= NextMagicRepair || NextMagicRepair > scanTime + 60.0 || !MagicMembers || MagicMembers.Length != members.Length
            If !checkRoster && members.Length
                checkRoster = PapyrusUtil.GetDiffActor(members,MagicMembers,true).Length > 0
            EndIf
            If checkRoster && members.Length
                ; MME updates slots in place. Keep a copy for comparison only.
                MagicMembers = PapyrusUtil.SliceActorArray(members,0)
                NextMagicRepair = scanTime + 60.0
            EndIf
        EndIf
        If checkRoster
            MMESprayRoster.Refresh()
        Else
            MMESprayRoster.CheckPlayer(Game.GetPlayer())
        EndIf
    EndIf
    MMESprayRoster.Observe(nearbyActors)
    If measure
        Float magicSeconds = Utility.GetCurrentRealTime() - magicStart
        If MMELog.Elapsed(scanTime, activeStart, scanSession) >= 0.0
            MMELog.MasterDiagnostic("[Milk Magic] room seconds=" + magicSeconds + " | refresh=" + checkRoster)
        EndIf
    EndIf
    ; Prompt maintenance can take several seconds in a crowd.''')
smart_registration = 'RegisterForModEvent("MMEExtensions_SmartNarration", "OnSmartNarration")'
assert player.count(smart_registration) == 2
player = player.replace(smart_registration, smart_registration + '\n    RegisterForModEvent("MMEExtensions_MilkReply", "OnMilkReply")')
player += '\n' + Path(__file__).with_name('milk_reply.inc').read_text(encoding='utf-8')
player += '\n' + Path(__file__).with_name('voice.inc').read_text(encoding='utf-8')
(out/'MMEAlertsController.psc').write_text(player,encoding='utf-8')
m=replace(m,'Event OnConfigInit()', 'Event OnConfigInit()\n    MMESpraySettings.Sync()')
# UI display units are separate from the integer MCP/save units.
milk_costs = (33,39,49,73,82)
powers = (74,76,78,80)
maid_bonuses = (75,77,79,81)
draw = [
    'Function DrawSpray()',
    f'    If !sprayIDs || sprayIDs.Length != {len(rows)}', f'        sprayIDs = new Int[{len(rows)}]',
    *(f'        sprayIDs[{i}] = -1' for i in sorted(legacy)),
    '    EndIf', '    SetCursorFillMode(LEFT_TO_RIGHT)', '    SetCursorPosition(0)',
    '    Float[] preview = MMESpraySettings.Preview(Game.GetPlayer())',
    '    String[] armorLabels = MilkArmorLabels()',
    '    String[] ammoLabels = MilkAmmoLabels()',
    f'    String secondsFormat = MMELocalization.Text("{time_format}")',
    f'    String variationFormat = MMELocalization.Text("{variation_format}")',
    '    Bool netMissing = !MMEAlertsSkyrimNet.IsAvailable() || JsonUtil.GetIntValue("/MMEAlerts/SkyrimNet","enabled",1) != 1',
]
# Cache the values that also switch other controls on and off.
parents = {12,15,19,20,28,33,50,52,59,62,64,67,73,82,89,90}
for i in sorted(parents):
    draw.append(f'    Int choice{i} = MMESpraySettings.Read({i})')
# A zero budget changes the effective limit without changing the saved mode.
draw.extend([
    '    String budgetLabel = MMELocalization.Text("Milk Budget")',
    '    If choice90 == 0 && choice89 < 2',
    '        budgetLabel += " (" + ammoLabels[2] + ")"',
    '    ElseIf choice90 == 0 && choice89 == 3',
    '        budgetLabel += " (" + ammoLabels[4] + ")"',
    '    EndIf',
])
disabled = {
    56:'choice89 == 3 || choice89 == 4', 90:'choice89 == 2 || choice89 == 4',
    3:'!choice33', 23:'!choice82 && !choice73', 13:'!choice12',
    21:'!choice20 && !choice28', 51:'choice50 <= 5', 53:'choice52 <= 5', 54:'choice19 <= 5',
    15:'netMissing',16:'netMissing || !choice15',85:'netMissing || !choice15',60:'netMissing || !choice12',
    61:'!choice59',84:'!choice59',62:'netMissing || !choice15 || !choice59',
    63:'netMissing || !choice15 || !choice59 || !choice62',
    65:'!choice64',66:'!choice64',69:'!choice64',68:'!choice67',
}
def draw_cell(i):
    if i is None:
        return 'AddEmptyOption()'
    if i=='armor':
        return 'sprayArmorMenu = AddMenuOption(MMELocalization.Text("Body Armor"), armorLabels[MMESpraySettings.ArmorMode()])'
    if i in previews:
        index = list(previews).index(i)
        return f'AddTextOptionST("MilkEstimate{index}", MMELocalization.Text("{previews[i][0]}"), MilkEstimate(preview[{index}]))'
    _,label,_,_,hi,_,unit,_ = rows[i]
    get=f'choice{i}' if i in parents else f'MMESpraySettings.Read({i})'
    text=f'MMELocalization.Text("{label}")'
    flags=f', (({disabled[i]}) as Int) * OPTION_FLAG_DISABLED' if i in disabled else ''
    if i == 90:
        text = 'budgetLabel'
    if i == 89:
        method=f'AddMenuOption({text}, ammoLabels[{get}])'
    elif hi == 1:
        method=f'AddToggleOption({text}, {get} == 1{flags})'
    else:
        if i in powers:
            get += ' * 0.01'
            fmt='"{2}"'
        elif i in milk_costs or i in maid_bonuses:
            get += ' * 0.1'
            fmt=f'"{{1}}{unit}"'
        elif i == 32:  # Aid keeps its original whole-percent MCP values.
            fmt='"{1}%"'
        elif i == 91:
            get += ' * 0.25'
            fmt=f'MMELocalization.Text("{shot_format}")'
        elif i in (51,53,54):
            fmt='variationFormat'
        elif unit==' seconds':
            fmt='secondsFormat'
        else:
            fmt=f'"{{0}}{unit}"'
        method=f'AddSliderOption({text}, {get}, {fmt}{flags})'
    return f'sprayIDs[{i}] = {method}'
cells = [cell for _,_,pairs in sections for pair in pairs for cell in pair]
assert sorted(i for i in cells if isinstance(i,int)) == sorted(set(range(len(rows)))-legacy)
assert sorted(i for i in cells if isinstance(i,str)) == sorted([*previews,'armor'])
assert len(cells) + 2*len(sections) <= 128
for left,right,pairs in sections:
    for heading in (left,right):
        draw.append(f'    AddHeaderOption(MMELocalization.Text("{heading}"))')
    for pair in pairs:
        draw.extend('    '+draw_cell(i) for i in pair)
draw.extend(['    sprayPage = true','EndFunction'])
draw.append(f'\nString[] Function MilkAmmoLabels()\n    String[] labels = new String[{len(ammo_modes)}]')
for index,label in enumerate(ammo_modes):
    draw.append(f'    labels[{index}] = MMELocalization.Text("{label}")')
draw.append('    Return labels\nEndFunction')
draw.append("""
String[] Function MilkArmorLabels()
    String[] labels = new String[3]
    labels[0] = MMELocalization.Text("Keep On")
    labels[1] = MMELocalization.Text("Off While Casting")
    labels[2] = MMELocalization.Text("Off While Equipped")
    Return labels
EndFunction

String Function MilkEstimate(Float amount)
    Int tenths = Math.Floor(amount * 10.0 + 0.5)
    Return ((tenths / 10) as String) + "." + (tenths % 10)
EndFunction""")
# Text rows leave room for the full label. SkyUI needs a unique state per row.
for index,(_,preview_help) in enumerate(previews.values()):
    draw.append(f"""
State MilkEstimate{index}
    Event OnHighlightST()
        SetInfoText(MMELocalization.Text("{preview_help}"))
    EndEvent
EndState""")
for event,body in {
    'MenuOpen':'SetMenuDialogOptions(MilkArmorLabels())\nSetMenuDialogStartIndex(MMESpraySettings.ArmorMode())\nSetMenuDialogDefaultIndex(0)',
    'MenuAccept':'MMESpraySettings.SetArmorMode(index)\nForcePageReset()',
    'Default':'MMESpraySettings.SetArmorMode(0)\nForcePageReset()',
    'Highlight':f'SetInfoText(MMELocalization.Text("{armor_help}"))',
}.items():
    line = next(x for x in m.splitlines() if x.startswith('Event OnOption'+event+'('))
    m = replace(m,line,line+'\n    If sprayPage && option >= 0 && option == sprayArmorMenu\n        '+body.replace('\n','\n        ')+'\n        Return\n    EndIf')
for event,body in {
    'MenuOpen':'SetMenuDialogOptions(MilkAmmoLabels())\nSetMenuDialogStartIndex(MMESpraySettings.Read(89))\nSetMenuDialogDefaultIndex(MMESpraySettings.Initial(89))',
    'MenuAccept':'MMESpraySettings.Write(89,index)\nForcePageReset()',
}.items():
    line = next(x for x in m.splitlines() if x.startswith('Event OnOption'+event+'('))
    m = replace(m,line,line+'\n    If sprayPage && option >= 0 && option == sprayIDs[89]\n        '+body.replace('\n','\n        ')+'\n        Return\n    EndIf')
power_slider = ' || '.join(f'si == {i}' for i in powers)
scaled = ' || '.join(f'si == {i}' for i in (*milk_costs,*maid_bonuses))
draw.append(f"""
Function ChangeMilkSetting(Int si, Int amount)
    Bool saved = MMESpraySettings.Write(si,amount)
    Bool playerSpray = si == 34 || si == 35 || si == 74 || si == 75
    Bool playerJet = si == 40 || si == 41 || si == 76 || si == 77
    If !playerSpray && !playerJet && si != 47 && si != 72 && (si < 78 || si > 81)
        ForcePageReset()
        Return
    EndIf
    If !saved
        Return
    EndIf
    If playerSpray || playerJet
        Float[] preview = MMESpraySettings.Preview(Game.GetPlayer())
        If !sprayPage || CurrentPage != Pages[5]
            Return
        EndIf
        ; Queue only the affected estimates. The slider refreshes them together.
        If playerSpray && si != 35
            SetTextOptionValueST(MilkEstimate(preview[0]),true,"MilkEstimate0")
        EndIf
        If playerSpray && si != 34
            SetTextOptionValueST(MilkEstimate(preview[1]),true,"MilkEstimate1")
        EndIf
        If playerJet && si != 41
            SetTextOptionValueST(MilkEstimate(preview[2]),true,"MilkEstimate2")
        EndIf
        If playerJet && si != 40
            SetTextOptionValueST(MilkEstimate(preview[3]),true,"MilkEstimate3")
        EndIf
    ElseIf !sprayPage || CurrentPage != Pages[5]
        Return
    EndIf
    If si < 74
        SetSliderOptionValue(sprayIDs[si],amount,"{{0}}")
    ElseIf {power_slider}
        SetSliderOptionValue(sprayIDs[si],amount * 0.01,"{{2}}")
    Else
        SetSliderOptionValue(sprayIDs[si],amount * 0.1,"{{1}}%")
    EndIf
EndFunction""")
for event,body in {
'Highlight':'SetInfoText(MMELocalization.Text(MMESpraySettings.Help(si)))',
'Select':'If MMESpraySettings.Maximum(si) == 1\n    MMESpraySettings.Write(si, 1 - MMESpraySettings.Read(si))\n    ForcePageReset()\nEndIf',
'Default':'ChangeMilkSetting(si, MMESpraySettings.ResetValue(si))',
'SliderOpen':'SetSliderDialogStartValue(MMESpraySettings.Read(si))\nSetSliderDialogDefaultValue(MMESpraySettings.ResetValue(si))\nSetSliderDialogRange(MMESpraySettings.Low(si), MMESpraySettings.High(si))\nSetSliderDialogInterval(MMESpraySettings.StepSize(si))',
'SliderAccept':'ChangeMilkSetting(si, Math.Floor(value + 0.5))'}.items():
    if event == 'SliderOpen':
        body = ('If si == 91\nSetSliderDialogStartValue(MMESpraySettings.Read(si) * 0.25)\n'
                'SetSliderDialogDefaultValue(MMESpraySettings.Initial(si) * 0.25)\n'
                'SetSliderDialogRange(0.25,2.0)\nSetSliderDialogInterval(0.25)\n'
                f'ElseIf {power_slider}\nSetSliderDialogStartValue(MMESpraySettings.Read(si) * 0.01)\n'
                'SetSliderDialogDefaultValue(MMESpraySettings.Initial(si) * 0.01)\n'
                'SetSliderDialogRange(0.0,2.0)\nSetSliderDialogInterval(0.05)\n'
                f'ElseIf {scaled}\nSetSliderDialogStartValue(MMESpraySettings.Read(si) * 0.1)\nSetSliderDialogDefaultValue(MMESpraySettings.Initial(si) * 0.1)\nIf si >= 74 && si <= 81\nSetSliderDialogRange(0,20)\nSetSliderDialogInterval(0.5)\nElse\nSetSliderDialogRange(0,10)\nSetSliderDialogInterval(0.1)\nEndIf\nElse\n'+body+'\nEndIf')
    if event == 'SliderAccept':
        body = f'If si == 91\nvalue *= 4.0\nElseIf {power_slider}\nvalue *= 100.0\nElseIf {scaled}\nvalue *= 10.0\nEndIf\n'+body
    line=next(x for x in m.splitlines() if x.startswith('Event OnOption'+event+'('))
    m=replace(m,line,line+'\n    Int si = -1\n    If sprayPage && option >= 0\n        si = sprayIDs.Find(option)\n    EndIf\n    If si >= 0\n        '+body.replace('\n','\n        ')+'\n        Return\n    EndIf')
(out/'MMEAlertsMCM.psc').write_text(m+'\n'+'\n'.join(draw)+'\n',encoding='utf-8')
# Use the same RaceMenu declarations for the regular and OStim-only builds.
race = Path(__file__).parent.parent/'mme-sdk/NiOverride.psc'
(out/'NiOverride.psc').write_bytes(race.read_bytes())
settings=Path(__file__).with_name('settings.inc').read_text()
timers = ' || '.join(f'i == {i}' for i,row in enumerate(rows) if row[6]==' seconds')
settings += f'\nBool Function UsesSeconds(Int i) Global\n    Return {timers}\nEndFunction\n'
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
    # Old slots stay available to migration and MCP, never to live spell math.
    if index in legacy:
        return ''
    key,_,default,*_ = rows[index]
    return f'{pad}values[{slot}] = StorageUtil.GetIntValue(p, "MMESpray.{key}", {default})\n'
for i in [*range(22),*range(59,89)]:
    if i not in split:
        settings += load(i,i)
settings += '    If npc\n'
for i,j in split.items():
    settings += load(i,j,'        ')
for i in [*range(29,33), *range(47,59), 89, 90, 91]:
    settings += load(i,i,'        ')
settings += '    Else\n'
for i in [*split, *range(33,47)]:
    settings += load(i,i,'        ')
settings += '        values[29] = 1\n        values[30] = 1\n    EndIf\n'
settings += '    Return values\nEndFunction\n'
(out/'MMESpraySettings.psc').write_text(settings)

bridge = (source/'MMEAlertsSkyrimNet.psc').read_text(encoding='utf-8-sig')
# Only this option includes milk spells. Keep each Maid's existing lore and custom edits.
maid_lore = 'Return MMENarrationText.Text("Lore", "milkmaid_lore", "actor", ResolveActorName(participant, "The Milk Maid"))'
bridge = replace(bridge, maid_lore, maid_lore + r' + "\n- A Milk Maid can squeeze her breasts to spray milk for fun, heal friends, or blast enemies. A playful splash is a friendly gesture."')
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
                            combatJson += ",\\"ammo\\":" + (MMESprayRoster.Ammo(candidate) as Int)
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
    Bool ammoAction = parts[2] == "ammo_on" || parts[2] == "ammo_off"
    If parts[2] == "spray_on" || parts[2] == "spray_off" || parts[2] == "aid_on" || parts[2] == "aid_off" || sillyAction || armorAction || reserveAction || ammoAction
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
        ElseIf ammoAction
            changed = MMESprayRoster.ChooseAmmo(student,(parts[2] == "ammo_on") as Int)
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
#combat-toggle{margin-left:8px;padding:4px 8px;font-size:14px;letter-spacing:normal;max-width:13em;vertical-align:middle;white-space:normal;text-transform:none}
@media(max-width:1000px){#combat-toggle{margin-left:4px;padding:4px 5px;font-size:13px;max-width:11em}}
#combat-toggle::after{content:" ▸"}
#combat-toggle[aria-expanded="true"]::after{content:" ▾"}
</style>''')
html = replace(html, '<th>Action</th>', '<th>Action<button id="combat-toggle" type="button" aria-controls="rows" aria-expanded="false" hidden></button></th>')
words = {k:translations[k] for k in buttons}
html = replace(html, 'const icons={follow:', "const magicWords="+json.dumps(words,ensure_ascii=False)+";\nconst icons={spray_on:'💦',spray_off:'💦',ammo_on:'🎯',ammo_off:'🎯',aid_on:'✚',aid_off:'✚',silly_on:'😂',silly_off:'😂',reserve_on:'🍼',reserve_off:'🍼',follow:")
# The header survives roster refreshes. Resolve its tooltip in the current language on hover or focus.
html = replace(html, 'tooltip.textContent=text;', "tooltip.textContent=typeof text==='function'?text():text;")
html = replace(html, "let collectionToken='';", '''let collectionToken='';
const combatToggle=document.getElementById('combat-toggle');
const combatKey='mme-roster-combat';
const combatDefaults={silly:'silly_default',strip:'strip_default',reserve:'reserve_default'};
let showCombat=false,combatLabel=key=>key;
explain(combatToggle,()=>combatLabel('Show or hide Milk Spell controls without changing anyone’s abilities.'));
try{showCombat=window.localStorage.getItem(combatKey)==='1';}catch(error){}
function displayCombat(){
 rows.setAttribute('data-combat',showCombat?'open':'closed');
 combatToggle.setAttribute('aria-expanded',String(showCombat));
 combatToggle.textContent=combatLabel(showCombat?'Hide Milk Spells':'Show Milk Spells');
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
     if(kind!=='ammo')title+=' ('+say(maid[kind+'Default']===1?'MCM default':'Preference')+')';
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
   magicButton('spray',player?'Milk Magic':'Offensive Milk Magic','Learn Milk Spray and Milk Jet.','Forget Milk Spray and Milk Jet.');
   if(!player)magicButton('ammo','Ammo','Use the MCM Ammo Mode. Turn off to ignore Ammo and Milk Budget for this Maid.');
   if(!player)magicButton('aid','Milk Aid','Learn Milk Aid to heal and rescue allies.','Forget Milk Aid.');
   if(!player)magicButton('reserve','Emergency Milk Reserves','When dry, drink one bottle of ordinary milk per fight to temporarily ignore milk costs and Ammo.');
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
target = layer/view
target.mkdir(parents=True,exist_ok=True)
(target/'index.html').write_text(html,encoding='utf-8')
