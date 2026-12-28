"""Build the optional HUD overlay against the selected MME menu variant."""
from pathlib import Path
import sys, shutil, json
here=Path(__file__).resolve().parent
root=here.parents[1]
out=Path(sys.argv[1])
out.mkdir(exist_ok=True,parents=True)
base=root/'Source/Scripts'
menu=(Path(sys.argv[2])/'MMEAlertsMCM.psc').read_text(encoding='utf-8-sig')
# General draws the original MME controls at fixed rows below our settings.
sound='    AddHeaderOption(MMELocalization.Text("Sound Effects"))'
columns='MMEOriginalSettings.DrawGeneralColumns(Self, 10, 9)'
assert menu.count(sound)==menu.count(columns)==1 and 'DrawPlayerMilkBar()' not in menu
menu=menu.replace(sound, '    Int meterRows = DrawPlayerMilkBar()\n'+sound)
menu=menu.replace(columns, 'MMEOriginalSettings.DrawGeneralColumns(Self, 10, 9 + meterRows)')
settings=[
 ('playerMilkBar','Player Milk Bar',1,'Show your milk above the compass when you are a Milk Maid or Milk Slave.',None),
 ('playerMilkBarDigits','Show Percentage',1,'Show your milk percentage in the middle of the bar. Overfilled milk can exceed 100%.',None),
 ('playerMilkBarScale','Milk Bar Size',100,'Change the size of the entire meter, including the number.',(60,140,5,'{0}%')),
 ('playerMilkBarX','Milk Bar X Offset',0,'Move left with negative values or right with positive values. Zero centers the bar.',(-960,960,1,'{0}')),
 ('playerMilkBarY','Milk Bar Y Offset',0,'Move the meter down with positive values or up with negative values. The screen edge limits movement.',(-20,1080,1,'{0}'))]
draw=['Int Function DrawPlayerMilkBar()', '    If Game.GetModByName("MME Extensions - Player Milk Bar.esp") == 255', '        Return 0', '    EndIf']
handlers=[]
for i,(key,label,default,help,slider) in enumerate(settings):
    state='HUD'+key
    read=f'JsonUtil.GetIntValue(SettingsFile, "{key}", {default})'
    args=f'"{state}", MilkBarLabel({2*i}), {read}'
    handlers.append('State '+state)
    if slider:
        low,high,step,fmt=slider
        draw.append(f'    AddSliderOptionST({args}, "{fmt}")')
        handlers.extend([f'''    Event OnSliderOpenST()
        SetSliderDialogStartValue({read})
        SetSliderDialogDefaultValue({default})
        SetSliderDialogRange({low}, {high})
        SetSliderDialogInterval({step})
    EndEvent
    Event OnSliderAcceptST(Float value)
        SaveBarPreference("{key}", value as Int)
        SetSliderOptionValueST({read}, "{fmt}")
    EndEvent'''])
    else:
        draw.append(f'    AddToggleOptionST({args} == 1)')
        handlers.append(f'''    Event OnSelectST()
        SaveBarPreference("{key}", 1 - {read})
        SetToggleOptionValueST({read} == 1)
    EndEvent''')
    handlers.append(f'''    Event OnHighlightST()
        SetInfoText(MilkBarLabel({2*i+1}))
    EndEvent
EndState
''')
draw.extend([f'    Return {len(settings)}', 'EndFunction','''Function SaveBarPreference(String prefName, Int setting)
    If MMEMenuCatalog.SavePreference(SettingsFile, prefName, False, setting)
        SendModEvent("MME_PlayerBarSettings")
    Else
        MMELog.Alarm("[MME Player Milk Bar] Could not save " + prefName, 2)
    EndIf
EndFunction
'''])
# Keep translations inside the overlay instead of replacing the user's language pack.
labels=json.loads((here/'labels.json').read_text(encoding='utf-8'))
labels['en']=[t for row in settings for t in (row[1],row[3])]
handlers.extend(['String Function MilkBarLabel(Int index)', '    String locale = MMEExtensionsNative.GetLocalizationLanguage()'])
for locale,lines in labels.items():
    assert len(lines)==len(settings)*2
    if locale!='en':
        handlers.append(f'    If locale == "{locale}"')
    for i,line in enumerate(lines):
        handlers.append(f'        If index == {i}\n            Return "{line}"\n        EndIf')
    if locale!='en':
        handlers.append('    EndIf')
handlers.extend(['    Return ""','EndFunction'])
(out/'MMEAlertsMCM.psc').write_text(menu+'\n'+'\n'.join(draw+handlers)+'\n',encoding='utf-8')
for script in here.glob('MME*.psc'):
    shutil.copyfile(script,out/script.name)
runner=(base/'MMERegressionTests.psc').read_text(encoding='utf-8-sig')
anchor='    AddSuite(counts, 16, MMEBottleTests.Run())'
assert runner.count(anchor)==1
runner=runner.replace(anchor,anchor+'\n    AddSuite(counts, 24, MMEPlayerMilkBarTests.Run())')
(out/'MMERegressionTests.psc').write_text(runner,encoding='utf-8')
