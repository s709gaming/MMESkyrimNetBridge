"""Exercise Troubleshoot handlers with stubbed game services and real menu branches."""
from itertools import product
from pathlib import Path
from types import SimpleNamespace as NS

from localization_contract import unlocalize
from test_tentacle_tiers import translate

scripts = Path(__file__).resolve().parents[1] / 'Source/Scripts'
menu = unlocalize((scripts / 'MMEAlertsMCM.psc').read_text())
select = menu.split('Event OnOptionSelect(Int option)', 1)[1].split('EndEvent', 1)[0]


def execute(lines, parameters='', **services):
    source = 'Function Check()\n' + lines + '\nEndFunction'
    exec(translate('Check', parameters, source), services)
    return services['Check']


def action(option):
    return select.split('ElseIf option == ' + option + '\n', 1)[1].split('\n    ElseIf ', 1)[0]


migration = menu.split('If !JsonUtil.HasIntValue(SettingsFile, "enablePapyrusTrace")', 1)[1]
migration = 'If !JsonUtil.HasIntValue(SettingsFile, "enablePapyrusTrace")' + migration.split('    EndIf', 1)[0] + 'EndIf'
for master, verbose in product((None, 0, 1), repeat=2):
    settings = {}
    if master is not None:
        settings['enablePapyrusTrace'] = master
    if verbose is not None:
        settings['enableVerbosePapyrusLogging'] = verbose
    expected = dict(settings)
    expected.setdefault('enablePapyrusTrace', 0)
    saves = []
    api = NS(HasIntValue=lambda file, key: key in settings,
             SetIntValue=lambda file, key, value: settings.update({key: value}),
             Save=lambda file, compact: saves.append(file))
    upgrade = execute(migration, JsonUtil=api, SettingsFile='settings')
    upgrade()
    upgrade()
    assert settings == expected and len(saves) == int(master is None)

for status, message in [('missing', 'No Papyrus log'), ('', 'Could not export'), ('report.log', 'Bug report saved')]:
    messages = []
    calls = []
    native = NS(ExportPapyrusLog=lambda: calls.append('export') or status)
    execute(action('createBugReportOption'), MMEExtensionsNative=native, Debug=NS(MessageBox=messages.append),
            MMELog=NS(MasterDiagnostic=lambda text: None))()
    assert calls == ['export'] and len(messages) == 1 and messages[0].startswith(message)
    if status == 'report.log':
        assert status in messages[0]

for dev, busy in product((False, True), repeat=2):
    calls = []
    env = dict(MMEDevQuickStart=NS(Enabled=lambda: dev), regressionRunning=busy,
               MMERegressionTests=NS(RunAll=lambda: calls.append('run') or 'result'),
               Debug=NS(MessageBox=calls.append))
    body = translate('RunDeveloperRegression', 'showReport=False', menu)
    exec(body.replace('\n', '\n    global regressionRunning\n', 1), env)
    execute(action('regressionOption'), RunDeveloperRegression=env['RunDeveloperRegression'])()
    assert env['regressionRunning'] == busy
    assert calls == (['run', 'result'] if dev and not busy else [])

controller = (scripts / 'MMEAlertsController.psc').read_text()
for timer in ('NextThoughtDebugUpdate', 'NextDebugUpdate'):
    uses = [line.strip() for line in controller.splitlines() if timer in line]
    assert len(uses) > 1 and all(line in (f'Float {timer} = 0.0', f'{timer} = 0.0') for line in uses)
assert 'If !MMEDevQuickStart.Enabled()' in (scripts / 'MMERegressionTests.psc').read_text()
print('PASS: logging upgrades, export results, developer guards and retired timers')
