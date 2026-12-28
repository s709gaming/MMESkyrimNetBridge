"""Check real prompt data and keep quiet refreshes quiet."""
from pathlib import Path
import hashlib,json,re,unittest
from test_tentacle_tiers import translate
R=Path(__file__).resolve().parents[1]
STATE=(R/'Source/Scripts/MMEActorPromptState.psc').read_text()
class Contracts(unittest.TestCase):
 def test_suspended_upgrade_calls_can_finish(self):
  ns={}
  exec(translate('BoolJson','value',STATE),ns)
  self.assertEqual([ns['BoolJson'](x) for x in (True,False)],['true','false'])
  for path in ['Source/Scripts','fomod/choices/ostim-only/Source/Scripts']:
   bridge=(R/path/'MMEAlertsSkyrimNet.psc').read_text()
   self.assertIn('Function TracePromptCallback(String callbackName, Actor target, String detail) Global',bridge)
   self.assertIn('String Function PromptCallbackReturn(String callbackName, Actor target, String value, String reason) Global',bridge)
   exec(translate('PromptCallbackReturn','callbackName,target,value,reason',bridge),ns)
   for value in ('', 'true', '{"enabled":false}'):
    self.assertEqual(ns['PromptCallbackReturn']('GetActorState',None,value,'legacy'),value)
   self.assertNotIn('recent milk drinker lore rendered',bridge)
 def test_callback_behavior_preserved(self):
  for key,digest in json.loads((R/'tools/prompt-callback-baseline.json').read_text()).items():
   file,name=key.split('|');s=(R/file).read_text()
   body=re.search(r'String Function '+name+r'\([^\n]*\) Global\n(.*?)EndFunction',s,re.S)[1]
   self.assertNotIn('TracePromptCallback(',body)
   self.assertNotIn('PromptCallbackReturn(',body)
   if name=='BreastfeedingPromptRole':
    self.assertIn('MMEGroupShoutController.PromptServiceForActor(participant)',body)
    body=body.replace('PromptServiceForActor(participant)','ServiceForActor(participant)')
   if name=='MilkLoreText':
    lore=s.split('Function ConfirmedMaidLore(',1)[1].split('\n',1)[1].split('EndFunction',1)[0].strip()
    body=body.replace('ConfirmedMaidLore(participant)',lore.removeprefix('Return '))
   if name=='GetActorState':
    self.assertEqual(body.strip(),'Return PublishActorState(target, True)')
    body=s.split('Function PublishActorState(',1)[1].split('\n',1)[1].split('EndFunction',1)[0]
    self.assertEqual(body.strip(),'Return WriteActorState(target, includeJson, None, False)')
    body=s.split('Function WriteActorState(',1)[1].split('\n',1)[1].split('EndFunction',1)[0]
    # Inline the lookup performed when the caller has no membership snapshot.
    body=body.replace('MilkQUEST milk = knownMilk\n    Bool maid = knownMaid\n    If !milk\n        milk = Quest.', 'MilkQUEST milk = Quest.')
    body=body.replace('        maid = MMEArmorScript.IsValidMilkMaid(target, milk)\n    EndIf','    Bool maid = MMEArmorScript.IsValidMilkMaid(target, milk)')
    # Expand the one per-actor leak lookup to compare the original public text.
    lookup='MMEMilkLeaks service\n        If target.Is3DLoaded()\n            service = MMEMilkLeakAPI.Manager()\n        EndIf\n        If !service'
    self.assertEqual(body.count('MMEMilkLeakAPI.Manager()'), 1)
    self.assertIn(lookup,body)
    body=body.replace(lookup,'If !target.Is3DLoaded() || MMEMilkLeakAPI.Manager() == None')
    body=body.replace('service.GetLeakSource(target)','MMEMilkLeakAPI.GetLeakSource(target)')
    # Compare the public path, expanding the always-true formatting branch.
    body=re.sub(r'    String result = ""\n    If includeJson\n        result = ([^\n]+)\n    EndIf',r'    String result = \1',body)
    body=re.sub(r'^.*StorageUtil.Set(?:Int|String)Value\(target, "MME.Prompt.[^\n]+\n','',body,flags=re.M)
   self.assertEqual(hashlib.sha256(re.sub(r'\s+','',body).encode()).hexdigest(),digest,key)
 def test_status_json_parses_even_when_the_vm_reuses_uppercase_booleans(self):
  ns={}
  exec(translate('StatusFlags','milkEnabled,armorEnabled',STATE),ns)
  result=next(line for line in STATE.splitlines() if 'result = ' in line and 'StatusFlags(' in line).split(' = ',1)[1]
  self.assertNotIn('BoolJson(',STATE.split('Function WriteActorState(',1)[1].split('EndFunction',1)[0])
  self.assertNotRegex(STATE.split('String Function StatusFlags',1)[1],r'Return "(true|false)"')
  from types import SimpleNamespace
  for milk in (True,False):
   for armor in (True,False):
    ns.update(milkEnabled=milk,armorEnabled=armor,name='NPC "A"',armorText='Test',leakText='',
              MMEAlertsSkyrimNet=SimpleNamespace(EscapeJsonString=lambda v:json.dumps(v)[1:-1]))
    data=json.loads(eval(result,{'__builtins__':{}},ns))
    self.assertEqual(data,dict(enabled=True,milkEnabled=milk,armorEnabled=armor,name='NPC "A"',armor='Test',leak=''))
 def test_change_only_and_master_gated(self):
  for path in ['Source/Scripts','fomod/choices/ostim-only/Source/Scripts']:
   source=(R/path/'MMEAlertsSkyrimNet.psc').read_text()
   self.assertNotIn('[MME Prompt Callback]',source)
   self.assertIn('GuidanceForRole(Actor participant, String role)',source)
  self.assertNotIn('Debug.Trace(',STATE)
  self.assertIn('If StorageUtil.GetStringValue(target, "MME.Prompt.Published", "") != signature',STATE)
  self.assertIn('MMELog.MasterDiagnostic("[MME Actor Prompt] direct snapshot published',STATE)
  self.assertIn('MMELog.Alarm("[MME Actor Prompt] SMOKE ALARM',STATE)
  self.assertEqual(STATE.count('BreastfeedingPromptRole(target)'),1)
  self.assertIn('GuidanceForRole(target, role)',STATE)
 def test_repeated_armor_checks_only_log_changes_or_a_reminder(self):
  from test_direct_prompt_state import Store
  from types import SimpleNamespace as NS
  for path in ['Source/Scripts','fomod/choices/ostim-only/Source/Scripts']:
   clock=[10.0]
   ns=dict(StorageUtil=Store(),Utility=NS(GetCurrentRealTime=lambda:clock[0]))
   script=(R/path/'MMEArmorScript.psc').read_text()
   exec(translate('WearerTraceDue','wearer,traceKey,detail',script),ns)
   lookup=ns['WearerTraceDue']
   self.assertTrue(lookup('a','lookup','shirt'))
   self.assertTrue(lookup('b','lookup','shirt'))
   self.assertFalse(lookup('a','lookup','shirt'))
   self.assertTrue(lookup('a','lookup','other'))
   exec(translate('ArmorTraceDue','traceKey,detail',script),ns)
   due=ns['ArmorTraceDue']
   self.assertTrue(due('lookup','player coat unsupported'))
   self.assertIn('WearerTraceDue(wearer, "MME.Trace.Lookup." + source, detail)',script)
   self.assertTrue(due('poll','player coat fitted'))
   self.assertFalse(due('lookup','player coat unsupported'))
   self.assertTrue(due('strip','player coat unsupported'))
   self.assertTrue(due('lookup','player coat fitted'))
   clock[0]=69.99
   self.assertFalse(due('lookup','player coat fitted'))
   clock[0]=70
   self.assertTrue(due('lookup','player coat fitted'))
   clock[0]=1
   self.assertTrue(due('lookup','player coat fitted'))
 def test_diagnostics_stay_out_of_routine_work(self):
  publish=STATE.split('Function RefreshOwned(',1)[1].split('EndFunction',1)[0]
  self.assertLess(publish.index('Bool diagnostic = MMELog.IsDiagnosticEnabled()'),publish.index('WriteActorState(target, False, milk, maid)'))
  gate=publish.index('If !diagnostic')
  self.assertLess(publish.index('"MME.Prompt.Ready", 1'),gate)
  self.assertLess(gate,publish.index('String signature ='))
  snapshot=STATE.split('Function TraceSnapshot(',1)[1].split('EndFunction',1)[0]
  self.assertLess(snapshot.index('GetFullnessState(target)'),snapshot.index('enablePapyrusTrace'))
  for path in ['Source/Scripts','fomod/choices/ostim-only/Source/Scripts']:
   net=(R/path/'MMEAlertsSkyrimNet.psc').read_text()
   self.assertNotIn('SkyrimNetApi.GetEntityUUID(',net)
   self.assertNotRegex(net,r'MMELog\.Diagnostic\(.*\+ (content|eventData)\)')
 def test_mcm_only_refreshes_prompt_changes(self):
  menu=(R/'Source/Scripts/MMEAlertsMCM.psc').read_text()
  self.assertIn('promptSettingsAtOpen = PromptSettings()',menu)
  self.assertRegex(menu,r'If promptSettingsAtOpen != PromptSettings\(\)\s+MMEActorPromptState.Initialize\(\)')
  keys=menu.split('String Function PromptSettings()',1)[1].split('EndFunction')[0]
  self.assertNotIn('landing',keys.lower())
  for key in ['enableMMEExtensions','enableSkyrimNetMilkStatuses','enableNearbyMilkArmorStatus','enableNippleSoreness']:
   self.assertIn(key,keys)
if __name__=='__main__':unittest.main()
