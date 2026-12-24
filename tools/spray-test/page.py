"""Generate the local SkyUI overlay and MCP settings from the same table."""
from pathlib import Path
import sys

out = Path(sys.argv[1])
source = Path(__file__).resolve().parents[2]/'Source/Scripts'
# key, label, default, minimum, maximum, step, display suffix, help
rows = [
('enabled','Player Learns Milk Spray',1,0,1,1,'','Learn or forget your spell. Casting requires a Milk Maid.'),
('range','Spray Range',100,50,200,25,'%','Adjust the reach of both streams on your next cast.'),
('milk','Milk Cost',1,0,10,1,'','Milk spent per interval. Zero makes milk optional.'),
('period','Milk Consumption Interval',5,1,30,1,' s','Seconds of spraying per payment. Short bursts count too.'),
('stamina','Stamina Cost per Second',5,0,50,1,'','Stamina spent each second. Zero disables the cost.'),
('level','Caster Level Multiplier',50,0,200,5,'%','Each caster’s level sets the base strength. Minimum 8 per second.'),
('bonus','Milk Maid Level Bonus',1,0,10,1,'%','Extra strength for each Milk Maid level.'),
('cap','Maximum Scaling Level',100,1,200,1,'','Caster levels above this limit give no extra strength.'),
('flinch','Friendly Flinching',1,0,1,1,'','Friends and bystanders briefly flinch outside combat.'),
('sound','Reaction Sounds',1,0,1,1,'','Play a fitting voice reaction. Respects the main sound switch.'),
('interval','Reaction Interval',2,1,15,1,' s','Seconds between flinches, sounds and arousal gains for each person.'),
('arousal','Arousal per Reaction',20,0,100,1,'','Arousal gained per reaction with a supported mod. Zero disables it.'),
('notify','Reaction Notifications',1,0,1,1,'','Show playful messages for friendly hits outside combat.'),
('cooldown','Notification Cooldown',5,1,60,1,' s','Seconds between messages across all targets.'),
('volume','Spray Volume',100,0,100,5,'%','Volume of the stream from the next cast. Zero mutes it independently of voices.'),
('narrate','Force Spray Narration',0,0,1,1,'','Ask the NPC you hit to respond through SkyrimNet. Uses AI requests.'),
('narrationDelay','Narration Cooldown',15,5,60,5,' s','Seconds between forced replies across all targets, including new casts.'),
('xp','Skill Experience',100,0,300,25,'%','Earn Restoration for healing and Destruction for damage. Player only. Zero disables XP.'),
('teach','Milk Maids Learn Milk Spray',0,0,1,1,'','Teach eligible NPC Milk Maids. Magelight choices override this default.'),
('healDelay','NPC Healing Cooldown',15,5,60,5,' s','Minimum time before a Maid can heal again or a patient can receive another burst.'),
('stagger','Stagger Enemies',1,0,1,1,'','Damaging Milk Spray hits can stagger enemies. Applies to you and NPCs.'),
('staggerDelay','Stagger Cooldown',15,5,60,5,' s','Seconds before the same enemy can stagger again, even if another Maid hits them.'),
]
def replace(s, a, b):
    assert s.count(a)==1,a
    return s.replace(a,b)
m = (source/'MMEAlertsMCM.psc').read_text(encoding='utf-8-sig')
m = replace(m,'Pages = new String[12]','Pages = new String[13]')
m = replace(m,'Pages.Length != 12','Pages.Length != 13')
for i in reversed(range(5,12)):
    m = m.replace(f'Pages[{i}]',f'Pages[{i+1}]')
m = replace(m,'    Pages[6] =','    Pages[5] = "Milk Spray"\n    Pages[6] =')
m = replace(m,'Event OnPageReset(String page)','Int[] sprayIDs\nBool sprayPage\nEvent OnPageReset(String page)\n    sprayPage = false')
m = replace(m,'    ElseIf page == Pages[4]','    ElseIf page == Pages[5]\n        DrawSpray()\n    ElseIf page == Pages[4]')
player = (source/'MMEAlertsController.psc').read_text(encoding='utf-8-sig')
player = replace(player,'        MMEDwemerAttachment.ReportLegacy()', '        MMESpraySettings.Sync()\n        MMEDwemerAttachment.ReportLegacy()')
player = replace(player,'        MMEArmorFamiliarity.Observe(nearbyActors)','        MMEArmorFamiliarity.Observe(nearbyActors)\n        MMESprayRoster.Refresh()')
player = replace(player,'    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)','    MMEAlertsSkyrimNet.SendMilkmaidCreated(candidate)\n    If candidate != Game.GetPlayer() && MMESprayRoster.Wants(candidate) && MMESprayRoster.Eligible(candidate)\n        MMESprayRoster.Apply(candidate,true)\n    EndIf')
player = replace(player,'    Float afterArmor = 0.0','    MMESprayRoster.Observe(nearbyActors)\n    Float afterArmor = 0.0')
(out/'MMEAlertsController.psc').write_text(player,encoding='utf-8')
m=replace(m,'Event OnConfigInit()', 'Event OnConfigInit()\n    MMESpraySettings.Sync()')
draw = ['Function DrawSpray()', '    MMESpraySettings.Reach(MMESpraySettings.Read(1))', '    sprayPage = true', f'    If !sprayIDs || sprayIDs.Length != {len(rows)}', f'        sprayIDs = new Int[{len(rows)}]', '    EndIf', '    SetCursorFillMode(TOP_TO_BOTTOM)', '    SetCursorPosition(0)']
# Append stable keys, but place the controls beside their related options.
for i in [0,18,19,1,2,3,4,5,6,7,17,8,20,21,9,10,11,12,13,14,15,16]:
    key,label,d,lo,hi,step,unit,helptext = rows[i]
    if i==8:
        draw.append('    SetCursorPosition(1)')
    if i in (0,5,8,15):
        draw.append('    AddHeaderOption("'+{0:'General',5:'Damage & Healing',8:'Reactions',15:'SkyrimNet'}[i]+'")')
    if i==5:
        draw.append('    AddTextOption("Base Damage & Healing", (MMESpraySettings.Power(Game.GetPlayer()) as String) + " /s", OPTION_FLAG_DISABLED)')
    get=f'MMESpraySettings.Read({i})'
    method=f'AddToggleOption("{label}", {get} == 1)' if hi==1 else f'AddSliderOption("{label}", {get}, "{{0}}{unit}")'
    draw.append(f'    sprayIDs[{i}] = {method}')
draw.append('EndFunction')
for event,body in {
'Highlight':'SetInfoText(MMESpraySettings.Help(si))',
'Select':'If MMESpraySettings.High(si) == 1\n    MMESpraySettings.Write(si, 1 - MMESpraySettings.Read(si))\n    ForcePageReset()\nEndIf',
'Default':'MMESpraySettings.Write(si, MMESpraySettings.Initial(si))\nForcePageReset()',
'SliderOpen':'SetSliderDialogStartValue(MMESpraySettings.Read(si))\nSetSliderDialogDefaultValue(MMESpraySettings.Initial(si))\nSetSliderDialogRange(MMESpraySettings.Low(si), MMESpraySettings.High(si))\nSetSliderDialogInterval(MMESpraySettings.StepSize(si))',
'SliderAccept':'MMESpraySettings.Write(si, Math.Floor(value + 0.5))\nForcePageReset()'}.items():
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
settings += f'\nInt[] Function Snapshot(Actor p) Global\n    Int[] values = new Int[{len(rows)}]\n'
for i,(key,_,d,*_) in enumerate(rows):
    settings += f'    values[{i}] = StorageUtil.GetIntValue(p, "MMESpray.{key}", {d})\n'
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
    const jet=actionButton('Milk Spray: '+(knows?'On':'Off'),knows?'spray_off':'spray_on',false,knows?'Forget Milk Spray.':'Learn Milk Spray.');
    jet.classList.add(knows?'mode-auto':'mode-manual');
    jet.setAttribute('aria-pressed',String(knows));
   }
   if(!player)actionButton('Find a Patron' """.rstrip())
target = out.parent/'MME Milk Spray Test'/view
target.mkdir(parents=True,exist_ok=True)
(target/'index.html').write_text(html,encoding='utf-8')
