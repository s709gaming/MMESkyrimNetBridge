from pathlib import Path
import re,unittest,sys
R=Path(__file__).resolve().parents[1]
def read(p):return (R/p).read_text(encoding='utf-8-sig')
def fn(s,n):
 m=re.search(r'(?ms)^(?:\w+ )?Function '+n+r'\([^\n]*\)(?: Global)?\n(.*?)^EndFunction',s)
 assert m,n
 return m[1]
class Contracts(unittest.TestCase):
 def test_old_publishers_are_inert_and_gameplay_remains(self):
  b=read('Source/Scripts/MMEAlertsSkyrimNet.psc');c=read('Source/Scripts/MMEAlertsController.psc')
  for n in ['SendCapacityMilestone','SendNearbyMilkStatuses','SendNearbyArmorStatuses']:
   self.assertNotIn('RegisterShortLivedEvent',fn(b,n));self.assertNotIn('.'+n+'(',c)
  self.assertNotIn('NextSkyrimNetUpdate = now',c)
  for token in ['ReactToCapacity(candidate, ReadCapacityCrossing(candidate), processLocalReactions)','MMEMilkLeakAPI.Observe(MilkFXBelow, NearbyRange)','QueueAutoSelfMilking(candidate)','PlayCapacityReaction(soundActor, soundKind)']:
   self.assertIn(token,c)
  self.assertNotIn('EvaluateMilkMaidFlavor(candidate)',fn(c,'ScanNearbyMilkMaids'))
 def test_read_only_framework_boundaries(self):
  s=read('Source/Scripts/MMEActorPromptState.psc')
  for token in ['RegisterForUpdate','AddSpell','ForceRef','SetActorValue','DirectNarration','getMilkMaximum(','getMilkCurrent(']:self.assertNotIn(token,s)
  s+=read('Source/Scripts/MMEArmorContext.psc')
  for token in ['MMEArmorScript.IsValidMilkMaid(target, milk)','ClassifyOriginalArmorInternal(milk, worn, "actor prompt", target, True)','ClassifyCustomArmor(worn)','GetDwemerPresentationProfile(worn)','service = MMEMilkLeakAPI.Manager()','If !service','service.GetLeakSource(target)']:self.assertIn(token,s)
  self.assertNotRegex(s,r'StorageUtil\.(?:Set|Unset|Adjust)\w+Value\([^\n]*"MME\.MilkMaid\.')
  self.assertIn('MMELog.MasterDiagnostic',s);self.assertIn('MMELog.Alarm',s);self.assertNotIn('Debug.Notification',s)
 def test_ally_gear_never_grants_milk_status(self):
  source=fn(read('Source/Scripts/MMEActorPromptState.psc'),'WriteActorState')
  self.assertIn('milkEnabled = milkEnabled && maid',source)
  self.assertIn('!MMEForcedMilkDrink.IsEligibleActor(target)',source)
  self.assertIn('!MMEFollowerArmorRescue.IsKnownAlly(target)',source)
  armor=read('Source/Scripts/MMEArmorContext.psc')
  for write in ['.GetClass(','.ClassifyForActor(','.ClassifyArmorQuiet(','.Request(','.NeedsRefit()']:
   self.assertNotIn(write,armor)
  self.assertIn('If !maid && armorText == ""',source)
  prompt=read('SkyrimNet/prompts/0260_mme_extensions_milkmaid.prompt')
  self.assertEqual(prompt.count('{% if '),prompt.count('{% endif %}'))
  self.assertIn('MME.Prompt.ArmorEnabled',prompt.split('Armor can be worn by an ally')[1])
 def test_two_part_equipped_only_language(self):
  source=fn(read('Source/Scripts/MMEActorPromptState.psc'),'WriteActorState')
  armor=source.split('    String armorText = ""',1)[1].split('    String leakText',1)[0]
  self.assertIn('MMEArmorContext.Describe(target, milk, name, maid)',armor)
  armor=read('Source/Scripts/MMEArmorContext.psc')
  for text in ['GetClassFast', 'armor_', 'Fitting(added)', 'claws', 'coils', 'suit', 'GetLockedArmor']:
   self.assertIn(text,armor)
  for text in ['Item:','ordinary or unrecognized','No body armor','savors','delights','Currently milking']:
   self.assertNotIn(text,armor)
  template=read('SkyrimNet/prompts/0260_mme_extensions_milkmaid.prompt')
  for text in ['Milk: {{','MME.Prompt.Leak','Milk state: unknown','Item:']:
   self.assertNotIn(text,template)
  self.assertIn('{# Decorator metadata:',template)
  self.assertIn('milk_now >= milk_max',template)
  self.assertIn("{{ actor_name }}'s breasts",template)
 def test_settings_and_quiet_classification(self):
  s=read('Source/Scripts/MMEAlertsMCM.psc');a=read('Source/Scripts/MMEArmorScript.psc')
  self.assertNotIn('skyrimNetStatusIntervalOption = Add',s)
  for key in ['enableSkyrimNetMilkStatuses','enableNearbyMilkArmorStatus','skyrimNetStatusInterval']:self.assertIn(key,s)
  self.assertNotIn('Bool quiet',a.split('Int Function ClassifyArmor(',1)[1].split('\n',1)[0])
  self.assertNotIn('Bool quiet',a.split('Int Function ClassifyOriginalArmor(',1)[1].split('\n',1)[0])
  self.assertIn('!quiet && GetArmorLookupDiagnostic()',fn(a,'ClassifyOriginalArmorInternal'))
 def test_mme_actions_and_prompts_have_one_source(self):
  legacy=R/'SKSE/Plugins/SkyrimNet'
  for folder,pattern in [('config/actions','mme_*.yaml'),('prompts','*_mme_*.prompt')]:
   self.assertEqual([],list((legacy/folder).rglob(pattern)))
  for name in ['actions/mme_breastfeeding_drink_from_target.yaml','actions/mme_breastfeeding_milk_share.yaml',
               'prompts/0260_mme_extensions_milkmaid.prompt','prompts/0950_mme_extensions_breastfeeding.prompt']:
   self.assertTrue((R/'SkyrimNet'/name).is_file(),name)
 def test_registration_and_render_time_native_reads(self):
  s=read('SkyrimNet/prompts/0260_mme_extensions_milkmaid.prompt')

  self.assertIn('MME.Prompt.Ready',s);self.assertIn('MME.Prompt.Epoch',s);self.assertNotIn('mme_actor_milk_state(',s)
  for key in ['MME.MilkMaid.MilkCount','MME.MilkMaid.MilkMaximum']:self.assertIn('"'+key+'"',s)
  self.assertNotIn('!IsExtensionsEnabled()',fn(read('Source/Scripts/MMEAlertsSkyrimNet.psc'),'RegisterPromptDecorator'))
  self.assertIn('MMEActorPromptState.Initialize()',fn(read('Source/Scripts/MMEAlertsSkyrimNet.psc'),'RegisterPromptDecorator'))
  self.assertIn('$scriptNames += "MMEActorPromptState"',read('build-package.ps1'))
 def test_existing_save_load_restores_all_callbacks_before_master_off(self):
  controller=read('Source/Scripts/MMEAlertsController.psc')
  load=re.search(r'(?ms)^Event OnNativeLifecycle\([^\n]*\)\n(.*?)^EndEvent',controller).group(1)
  registration=load.index('MMEAlertsSkyrimNet.RegisterPromptDecorator()')
  self.assertLess(load.index('If reason == "load"'),registration)
  self.assertLess(load.index('If Game.GetModByName("SkyrimNet.esp") != 255'),registration)
  self.assertLess(registration,load.index('If !IsExtensionsEnabled()'))
  self.assertEqual(load.count('RegisterPromptDecorator()'),1)
  self.assertNotIn('InitializeController(',load)
  self.assertNotIn('ApplyDefaults(',load)
  self.assertNotIn('ScheduleTestSetup(',load)
  self.assertIn('MMELog.MasterDiagnostic("[MME Actor Prompt] save-load recovery entry',load)
  bridge=fn(read('Source/Scripts/MMEAlertsSkyrimNet.psc'),'RegisterPromptDecorator')
  self.assertEqual(bridge.count('SkyrimNetApi.RegisterDecorator('),0)
  self.assertNotIn('!IsExtensionsEnabled()',bridge)
  self.assertIn('MMEActorPromptState.Initialize()',bridge)
  for name in ['mme_milkmaid_prompt_debug','mme_breastfeeding_role','mme_recent_milk_drinker','mme_actor_milk_state','mme_milk_lore_text','mme_breastfeeding_guidance_text']:
   self.assertNotIn('SkyrimNetApi.RegisterDecorator("'+name+'"',bridge)
 def test_narration_rechecks_before_submit(self):
  s=read('Source/Scripts/MMEAlertsSkyrimNet.psc')
  for name in ['NarrateMilkFull','NarrateMilkHalfFull']:
   body=fn(s,name);self.assertLess(body.index('GetFullnessState(milkMaid)'),body.index('SkyrimNetApi.DirectNarration'))
if __name__=='__main__':unittest.main(testRunner=unittest.TextTestRunner(stream=sys.stdout))
