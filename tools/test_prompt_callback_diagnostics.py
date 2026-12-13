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
   if name=='GetActorState':
    body=re.sub(r'^.*StorageUtil.Set(?:Int|String)Value\(target, "MME.Prompt.[^\n]+\n','',body,flags=re.M)
   self.assertEqual(hashlib.sha256(re.sub(r'\s+','',body).encode()).hexdigest(),digest,key)
 def test_status_json_parses_even_when_the_vm_reuses_uppercase_booleans(self):
  ns={}
  exec(translate('StatusFlags','milkEnabled,armorEnabled',STATE),ns)
  result=next(line for line in STATE.splitlines() if 'String result = ' in line).split(' = ',1)[1]
  self.assertNotIn('BoolJson(',STATE.split('Function GetActorState(',1)[1].split('EndFunction',1)[0])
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
 def test_mcm_only_refreshes_prompt_changes(self):
  menu=(R/'Source/Scripts/MMEAlertsMCM.psc').read_text()
  self.assertIn('promptSettingsAtOpen = PromptSettings()',menu)
  self.assertRegex(menu,r'If promptSettingsAtOpen != PromptSettings\(\)\s+MMEActorPromptState.Initialize\(\)')
  keys=menu.split('String Function PromptSettings()',1)[1].split('EndFunction')[0]
  self.assertNotIn('landing',keys.lower())
  for key in ['enableMMEExtensions','enableSkyrimNetMilkStatuses','enableNearbyMilkArmorStatus','enableNippleSoreness']:
   self.assertIn(key,keys)
if __name__=='__main__':unittest.main()
