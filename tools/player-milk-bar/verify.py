"""Check the overlay archive, movie and settings. Optional isolated SWF test fixtures."""
from pathlib import Path
from zipfile import ZipFile
import sys
import widget
from movie import run, var

def check_controls(files):
    menu = files['Source/Scripts/MMEAlertsMCM.psc'].decode('utf-8-sig')
    widget_source = files['Source/Scripts/MMEPlayerMilkBar.psc'].decode('utf-8-sig')
    def body(name):
        return menu.split('Function ' + name + '()', 1)[1].split('EndFunction', 1)[0]
    general = body('DrawGeneralPage')
    assert general.index('Dashboard & Notifications') < general.index('MCPNotifications') < general.index('DrawPlayerMilkBar()') < general.index('Sound Effects')
    assert 'DrawPlayerMilkBar()' not in body('DrawBodyPage')
    meter = body('DrawPlayerMilkBar')
    assert 'GetModByName("MME Extensions - Player Milk Bar.esp") == 255' in meter
    assert meter.index('Return 0') < meter.index('AddToggleOptionST')
    # The forwarded production settings begin at the next free row on the right.
    panel = general.split('SetCursorPosition(1)', 1)[1]
    assert panel.count('Add') == 9
    assert 'DrawGeneralColumns(Self, 10, 9 + meterRows)' in panel
    assert meter.count('Add') == 5 and 'Return 5' in meter
    assert menu.count('JsonUtil.GetIntValue(SettingsFile, "playerMilkBar", 1)') == 3
    assert 'JsonUtil.GetIntValue(file, "playerMilkBar", 1) == 1' in widget_source

def check(path):
    with ZipFile(path) as archive:
        assert archive.testzip() is None
        files={n.replace('\\','/'):archive.read(n) for n in archive.namelist() if not n.endswith('/')}
    swf='Interface/exported/widgets/mmeextensions/PlayerMilkBar.swf'
    esp='MME Extensions - Player Milk Bar.esp'
    assert files[swf]==widget.build()
    assert files[esp].startswith(b'TES4')
    required={esp,swf}
    for name in ('MMEAlertsMCM','MMEPlayerMilkBar','MMEPlayerMilkBarMath','MMEPlayerMilkBarTests','MMERegressionTests'):
        script='Scripts/'+name+'.pex'
        required.update((script,'Source/Scripts/'+name+'.psc'))
        assert files[script].startswith(bytes.fromhex('fa57c0de'))
    assert required==set(files), set(files)^required
    check_controls(files)
    meter=files['Scripts/MMEPlayerMilkBar.pex'].lower()
    assert b'::ready_var' not in meter and b'::widgetroot_var' not in meter
    runner=files['Scripts/MMERegressionTests.pex']
    assert b'mmeplayermilkbartests' in runner.lower()
    menu=files['Scripts/MMEAlertsMCM.pex']
    for text in ('playerMilkBar','playerMilkBarDigits','playerMilkBarScale','playerMilkBarX','playerMilkBarY','玩家乳量条','Размер шкалы','백분율 표시'):
        assert text.encode() in menu,text
    assert b'MME_PlayerBarSettings' in menu
    print('PASS: compiled quest scripts, localized menu, regression runner, exact SWF and archive contents')

def fixtures(folder):
    folder.mkdir(parents=True,exist_ok=True)
    for n in (0,.25,50,76,99.75,100,125):
        (folder/f'{n}.swf').write_bytes(widget.build(n))
    for name,values in [('off',[50,100,0,0,1]),('move',[50,60,30,1,1]),('drain',[25,100,0,1,0]),('hide',None)]:
        action=run(var('widget'),'setMilk',100,100,0,1,1,0,0,0)
        if values:
            action+=run(var('widget'),'setMilk',*values,100,15,15)
        else:
            action+=run(var('widget'),'showBar',False)
        (folder/f'{name}.swf').write_bytes(widget.movie_data(action))

if __name__=='__main__':
    check(Path(sys.argv[1]))
    if len(sys.argv)>2:
        fixtures(Path(sys.argv[2]))
