"""Validate addon composition and exercise production Papyrus publisher boundaries."""
from pathlib import Path
from types import SimpleNamespace as NS
import hashlib,json,re,sys,unittest,xml.etree.ElementTree as ET
from test_tentacle_tiers import translate
ROOT=Path(__file__).resolve().parents[1]
class FullnessAddon(unittest.TestCase):
 def test_only_selected_idle_assets(self):
  addon=ROOT/'fomod/choices/milk-fullness-idles'
  manifest=json.loads((ROOT/'tools/fullness-idle-assets.json').read_text())
  self.assertEqual(len(list(addon.rglob('*.hkx'))),4)
  self.assertFalse(list(addon.rglob('*.esp')))
  for item in manifest:
   path=addon/item['destination'];self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(),item['sha256'])
   self.assertIn(path.name,['mt_idle.hkx','sneakmtidle.hkx'])
 def test_priority_chance_and_no_modesty_dependency(self):
  configs=list((ROOT/'fomod/choices/milk-fullness-idles').rglob('config.json'))
  subs=[json.loads(p.read_text()) for p in configs if 'priority' in json.loads(p.read_text())]
  self.assertEqual(len(subs),4)
  self.assertEqual(len({c['priority'] for c in subs}),4)
  for c in subs:
   self.assertTrue(9001005<c['priority']<2123100913)
   self.assertTrue(c['interruptible']);self.assertTrue(c['replaceOnLoop'])
   rule=c['conditions'][-1];self.assertEqual(rule['condition'],'OR')
   full,mid,cover=rule['Conditions']
   self.assertEqual(full['Conditions'][1]['condition'],'MMEFullMilkIdle')
   self.assertEqual(full['Conditions'][2]['Numeric value']['value'],.25)
   self.assertFalse(full['Conditions'][2]['State']['shouldResetOnLoopOrEcho'])
   self.assertEqual(cover['condition'],'MMEFollowerCover')
   chance=rule['Conditions'][1]['Conditions'][1]
   self.assertEqual(chance['Numeric value']['value'],.1)
   self.assertFalse(chance['State']['shouldResetOnLoopOrEcho'])
   self.assertNotIn('Modesty_Keyword',json.dumps(c));self.assertNotIn('SexLabAroused',json.dumps(c))
 def test_normal_and_shield_guards_are_exclusive(self):
  root=ROOT/'fomod/choices/milk-fullness-idles/Meshes/actors/character/animations/OpenAnimationReplacer/MME_FullnessIdles'
  for folder in ['Standing','StandingShield','Sneaking','SneakingShield']:
   c=json.loads((root/folder/'config.json').read_text())['conditions']
   shield=next(x for x in c if x['condition']=='IsEquippedType')
   self.assertEqual(shield['Type']['value'],11)
   self.assertEqual(shield['negated'],not folder.endswith('Shield'))
   self.assertTrue(next(x for x in c if x['condition']=='IsWeaponDrawn')['negated'])
 def test_fomod_and_marker(self):
  root=ET.parse(ROOT/'fomod/ModuleConfig.xml').getroot()
  folder=next(x for x in root.iter('folder') if x.get('source')=='fomod/choices/milk-fullness-idles')
  self.assertEqual(folder.get('destination'),'')
  marker=ROOT/'fomod/choices/milk-fullness-idles/SKSE/Plugins/StorageUtilData/MMEAlerts/FullnessIdleAddon.json'
  self.assertTrue(json.loads(marker.read_text())['installed'])
 def test_idle_preference_independent_of_marker(self):
  scripts=ROOT/'Source/Scripts'
  mcm=(scripts/'MMEAlertsMCM.psc').read_text()
  state=(scripts/'MMEFullnessState.psc').read_text()
  catalog=(scripts/'MMEMenuCatalog.psc').read_text()
  # Execute the Body row, shared menu guard and native preference update.
  row=mcm.split('AddHeaderOption(MMELocalization.Text("Milk Fullness Reactions"))',1)[1].split('    capacityOption =',1)[0]
  ns={'OPTION_FLAG_NONE':0,'OPTION_FLAG_DISABLED':1,'SettingsFile':'/MMEAlerts/Settings',
      'MMELocalization':NS(Text=str),'MMEAlertsController':NS(IsExtensionsEnabled=lambda:True)}
  exec(translate('IsAddonInstalled','',state),ns)
  exec(translate('Configure','',state),ns)
  exec(translate('BlockReason','field',catalog),ns)
  ns['MMEFullnessState']=NS(IsAddonInstalled=ns['IsAddonInstalled'])
  exec(translate('Draw','','Function Draw()'+row+'EndFunction'),ns)
  key='enableMilkFullnessIdles'
  for installed in (False,True):
   for initial in (None,1,0):
    with self.subTest(installed=installed,initial=initial):
     values={} if initial is None else {key:initial}
     rows=[];enabled=[]
     ns.update(JsonUtil=NS(JsonExists=lambda f:installed,GetIntValue=lambda f,k,d:values.get(k,d)),
               AddToggleOption=lambda label,value,flag=0:rows.append((value,flag)),
               MMEExtensionsNative=NS(SetMilkFullnessIdlesEnabled=enabled.append))
     ns['Draw']()
     self.assertEqual(rows,[(initial!=0,0)])
     self.assertEqual(ns['BlockReason'](key),'')
     self.assertEqual(ns['IsAddonInstalled'](),installed)
     ns['Configure']()
     values[key]=0
     ns['Configure']()
     self.assertEqual(enabled,[initial!=0,False])
 def test_publisher_never_reads_milk_for_nonmaids(self):
  source=(ROOT/'Source/Scripts/MMEFullnessState.psc').read_text()
  source=re.sub(r'\s*MMELog\.MasterDiagnostic\([^\n]*\)', '\n        Trace("log")',source)
  source=re.sub(r'\s*MMELog\.Alarm\([^\n]*\)', '\n                Alarm()',source)
  for maid,current,maximum,probe in [(False,3.,4.,False),(True,0.,4.,False),(True,1.,4.,False),
                                      (True,4.,8.,False),(True,4.01,8.,True),(True,8.,8.,True)]:
   calls=[];reads=[];alarms=[];checks=[]
   actor=NS(Is3DLoaded=lambda:True)
   ns={'Quest':NS(GetQuest=lambda name:object()),'MilkQUEST':lambda x:x,'MMEExtensionsNative':NS(GetFullnessEpoch=lambda:5,PublishFullnessState=lambda *args:calls.append(args) or -2),'MMEAlertsController':NS(IsExtensionsEnabled=lambda:True),'MMEArmorScript':NS(IsValidMilkMaid=lambda *args:maid),'StorageUtil':NS(HasFloatValue=lambda *a:True,GetFloatValue=lambda a,k,d:reads.append(k) or (current if k.endswith('MilkCount') else maximum),UnsetIntValue=lambda *a:None),'MMEAnimationSafety':NS(GetStartBlockReason=lambda *a:''),'JsonUtil':NS(GetFloatValue=lambda *a:15.),'Alarm':lambda:alarms.append(True)}
   exec(translate('SnapshotLifetime','',source),ns)
   ns['MMEAnimationSafety'].GetStartBlockReason=lambda *a:checks.append(a) or ''
   ns['StorageUtil'].HasIntValue=lambda *a:False
   exec(translate('PublishSample','target,epoch,milk,lifetime,eligible',source),ns)
   exec(translate('RefreshForScan','target,epoch,milk,lifetime',source),ns)
   exec(translate('Refresh','target',source),ns);ns['Refresh'](actor)
   self.assertEqual(reads!=[],maid)
   self.assertEqual(calls[0][2:4],(current,maximum) if maid else (-1.,-1.))
   self.assertEqual(len(checks),int(probe))
   self.assertEqual(calls[0][4],probe)
   if maid and current == maximum * .5:
    self.assertEqual(ns['PublishSample'](actor,5,None,35.,True),1)
    self.assertEqual(checks,[])
   self.assertEqual(calls[0][-1],35.)
   self.assertFalse(alarms)
 def test_one_snapshot_per_room_including_sparse_lists(self):
  script=(ROOT/'Source/Scripts/MMEFullnessState.psc').read_text()
  calls=[]; reads=[]
  milk=NS(MilkMaidFaction='maids')
  ns=dict(Configure=lambda:None, MMEExtensionsNative=NS(GetFullnessEpoch=lambda:reads.append('epoch') or 5,
          RoomMaidFacts=lambda actors,f:[1,-1,0,0,-1]),
          Quest=NS(GetQuest=lambda _:reads.append('quest') or milk),
          MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
          StorageUtil=NS(HasFloatValue=lambda actor,key:actor in ('b','dead')),
          SnapshotLifetime=lambda:reads.append('ttl') or 35, PublishSample=lambda *args:calls.append(args) or 2)
  script=script.replace('Faction maids =','maids =').replace('Int[] facts =','facts =')
  exec(translate('SampleRoom','nearby,reactions',script),ns)
  self.assertEqual(ns['SampleRoom'](['a',None,'b','visitor','dead'],True),[-1,-1,2,-1,-1])
  self.assertEqual(reads,['epoch','quest','ttl'])
  self.assertEqual(calls,[(a,5,milk,35,valid) for a,valid in [('a',True),('b',True),('visitor',False),('dead',False)]])
 def test_cache_hooks_and_api_do_not_depend_on_sound_toggle(self):
  source=(ROOT/'Source/Scripts/MMEFullnessState.psc').read_text()
  self.assertNotIn('enableMovement',source)
  controller=(ROOT/'Source/Scripts/MMEAlertsController.psc').read_text()
  self.assertIn('MMEFullnessState.SampleRoom(nearbyActors, True)',controller)
  debug=(ROOT/'Source/Scripts/MMEDebug.psc').read_text()
  for actor in ['BFSource','BFDrinker']:
   self.assertIn('MMEFullnessState.Block('+actor+', "bf:" + BFRequest, True)',debug)
  for actor in ["fullnessSource","fullnessDrinker"]:
   self.assertIn("MMEFullnessState.Block("+actor+", fullnessOwner, False)",debug)
  terminal=debug.split("Function BFTerminal(",1)[1]
  self.assertLess(terminal.index("Actor fullnessSource = BFSource"),terminal.index("PublishBreastfeedingStage"))
  api=(ROOT/'Source/Scripts/MMEExtensionsAPI.psc').read_text()
  for name in ['GetMilkFullnessState','GetMilkFullnessPercent','IsMilkFullnessStateValid','GetMilkFullnessSnapshot','GetMilkFullnessAgeSeconds']:
   self.assertIn('Function '+name+'(',api)
if __name__=='__main__':unittest.main(testRunner=unittest.TextTestRunner(stream=sys.stdout))
