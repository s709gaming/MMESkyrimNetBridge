"""Execute actual expiry/cleanup source; template render tests cover consumption."""
from pathlib import Path
from types import SimpleNamespace as NS
import re,unittest
from test_tentacle_tiers import translate,Memory,ActorSnapshot
R=Path(__file__).resolve().parents[1]
SOURCE=(R/'Source/Scripts/MMEActorPromptState.psc').read_text()
class Store(Memory):
 GetStringValue=Memory.GetFloatValue
 SetStringValue=Memory.SetFloatValue
 UnsetStringValue=Memory.UnsetFloatValue
 def FormListClear(self,a,k):self.lists[a,k]=[]
def choices(store):
 ns={'StorageUtil':store}
 source=(R/'Source/Scripts/MMEArmorContext.psc').read_text().replace(' as Int','')
 exec(translate('Choices','player,canFit,canDetach,special,resize',source),ns)
 return NS(Choices=ns['Choices'])
class Expiry(unittest.TestCase):
 def setUp(self):
  self.store=Store();self.now=100.0
  self.ns={'StorageUtil':self.store, 'Game':NS(GetPlayer=lambda:'player'),'MMEArmorContext':choices(self.store),'Utility':NS(GetCurrentRealTime=lambda:self.now),'MMELog':NS(MasterDiagnostic=lambda *a:None)}
  src=re.sub(r'(?m)^.*MMELog.MasterDiagnostic[^\n]*','',SOURCE)
  for name,args in [('NextExpiry',''),('TrackRecent','target'),('ExpireRecent',''),('Invalidate','target,reason="test"')]:exec(translate(name,args,src),self.ns)
 def mark(self,a,time):
  self.store.SetFloatValue(a,'MME.Extensions.SkyrimNet.RecentMilkDrink',time)
  self.store.SetIntValue(a,'MME.Prompt.Recent',1)
  self.store.SetStringValue(a,'MME.Prompt.Lore','lore')
  self.ns['TrackRecent'](a)
 def test_exact_expiry_and_maid_lore_preserved(self):
  self.mark('player',100);self.mark('npc',120)
  self.store.SetIntValue('player','MME.Prompt.IsMaid',1)
  self.now=189.9;self.ns['ExpireRecent']();self.assertEqual(self.store.GetIntValue('player','MME.Prompt.Recent'),1)
  self.now=190;self.ns['ExpireRecent']();self.assertEqual(self.store.GetIntValue('player','MME.Prompt.Recent'),0)
  self.assertEqual(self.store.GetStringValue('player','MME.Prompt.Lore'),'lore')
  self.assertEqual(self.store.GetIntValue('npc','MME.Prompt.Recent'),1)
  self.now=210;self.ns['ExpireRecent']();self.assertEqual(self.store.GetStringValue('npc','MME.Prompt.Lore'),'')
  self.assertEqual(self.ns['NextExpiry'](),0)
 def test_repeated_drink_and_clock_rollback(self):
  self.mark('player',100);self.mark('player',150)
  self.now=191;self.ns['ExpireRecent']();self.assertEqual(self.store.GetIntValue('player','MME.Prompt.Recent'),1)
  self.assertEqual(self.ns['NextExpiry'](),240)
  self.now=10;self.ns['ExpireRecent']();self.assertEqual(self.store.GetIntValue('player','MME.Prompt.Recent'),0)
 def test_invalidation_drops_ready_and_actor_text(self):
  self.store.SetIntValue('player','MME.Prompt.Ready',1);self.store.SetStringValue('player','MME.Prompt.Lore','old')
  self.store.SetStringValue('npc','MME.Prompt.Lore','other')
  self.ns['MMEArmorContext'].Choices('player',False,True,True,True)
  self.ns['Invalidate']('player');self.assertEqual(self.store.GetIntValue('player','MME.Prompt.Ready'),0)
  for key in ['CanDetach','CanFit','Special','CanRefit']:
   self.assertEqual(self.store.GetIntValue('player','MME.Prompt.'+key,-1),0)
  self.assertFalse(('player','MME.Prompt.Lore') in self.store.values)
  self.assertEqual(self.store.GetStringValue('npc','MME.Prompt.Lore'),'other')
 def test_lifecycle_and_no_cache_dependency(self):
  bridge=(R/'Source/Scripts/MMEAlertsSkyrimNet.psc').read_text()
  self.assertNotIn('SkyrimNetApi.RegisterDecorator(',bridge)
  for p in (R/'SkyrimNet/prompts').glob('*.prompt'):
   self.assertNotRegex(p.read_text(),r'mme_(milkmaid_prompt_debug|recent_milk_drinker|actor_milk_state|milk_lore_text|breastfeeding_role|breastfeeding_guidance_text)\(')
  for file,token in [('MMEAlertsController','MMEActorPromptState.ObserveFrom(nearbyActors, caller)'),('MMEAlertsMCM','Event OnConfigClose()'),('MMENarrationText','MMEActorPromptState.Initialize()'),('MMEDebug','MMEActorPromptState.Refresh(promptSource)'),('MMEMilkLeaks','MMEActorPromptState.Refresh(target)')]:self.assertIn(token,(R/'Source/Scripts'/f'{file}.psc').read_text())
  quest=(R/'Source/MMECompatibilityOverrides/MilkQUEST.psc').read_text()
  removal=re.search(r'(?ms)^Function MaidRemove\(Actor akActor\)\n.*?^EndFunction',quest)[0]
  self.assertEqual(removal.count('MMEActorPromptState.Invalidate('),2)
  self.assertIn('MMEActorPromptState.Invalidate(akActor, "MME maid removal")',removal)
  self.assertIn('MMEActorPromptState.Invalidate(akActor, "MME maid removal complete")',removal)

class Publishing(unittest.TestCase):
 def setUp(self):
  self.store=Store();self.present=True;self.enabled=1;self.maid=set();self.hits=[]
  self.player=type('Actor',(),{'IsDead':lambda a:False,'IsDisabled':lambda a:False})()
  self.ns={'StorageUtil':self.store,'MMEArmorContext':choices(self.store),'Game':NS(GetPlayer=lambda:self.player,GetModByName=lambda n:1 if self.present else 255),'JsonUtil':NS(GetIntValue=lambda *a:self.enabled),
           'MMEAlertsSkyrimNet':NS(RecentMilkDrinkerPrompt=lambda a:'',ConfirmedMaidLore=lambda a:'edited lore',BreastfeedingPromptRole=lambda a:'',GuidanceForRole=lambda a,r:''),
           'MMELog':NS(MasterDiagnostic=lambda *a:None),'GetActorState':lambda a:self.hits.append(a),'TrackRecent':lambda a:None}
  src=re.sub(r'(?m)^.*MMELog.MasterDiagnostic[^\n]*','',SOURCE).replace(' as Int','')
  # Exercise both standalone settings reads and the actual writer. The native gate is tested separately.
  src=src.split('    String signature = (maid as String)',1)[0]+'EndFunction'
  self.ns['MMELog'].IsDiagnosticEnabled=lambda:False
  self.now=100
  self.ns.update(Quest=NS(GetQuest=lambda _:True),MMEArmorScript=NS(IsMMEMilkMaid=lambda a,m:a in self.maid),
                 Utility=NS(GetCurrentRealTime=lambda:self.now),WriteActorState=lambda a,include,m,maid:self.ns['GetActorState'](a))
  exec(translate('SweepDue','now,last',SOURCE),self.ns)
  exec(translate('ObserveFrom','nearby,caller',SOURCE),self.ns)
  for name,args in [('RefreshConfig',''),('Invalidate','target,reason="test"'),('RefreshOwned','target'),('Refresh','target')]:exec(translate(name,args,src),self.ns)
  self.ns['RefreshCurrent']=self.ns['RefreshOwned']
 def test_room_updates_arrivals_departures_and_invalidated_actors_between_sweeps(self):
  a,b,c=self.player,object(),object()
  def refresh(actor):
   self.hits.append(actor)
   self.store.SetIntValue(actor,'MME.Prompt.Ready',1)
  self.ns['RefreshCurrent']=refresh
  def scan(now,actors,expected):
   self.now=now
   self.hits.clear()
   self.ns['ObserveFrom'](ActorSnapshot(actors),'capacity')
   self.assertCountEqual(self.hits,expected)
   self.assertCountEqual(self.store.lists[None,'MME.Prompt.Observed'],actors if self.enabled else [])
  scan(100,[a,b],[a,b])
  scan(105,[a,b],[])
  scan(110,[b,c],[c])
  self.assertEqual(self.store.GetIntValue(a,'MME.Prompt.Ready'),0)
  self.ns['Invalidate'](b)
  scan(115,[b,c],[b])
  scan(130,[b,c],[])
  scan(135,[b,c],[c])
  scan(145,[b,c],[b])
  scan(1,[b,c],[b,c])
  self.enabled=0
  scan(2,[b,c],[])
  self.enabled=1
  scan(3,[b,c],[b,c])
 def test_overdue_maintenance_spreads_across_scans_without_starving_any_actor(self):
  for size in (1,2,3,4,5,8,13):
   party=ActorSnapshot([object() for _ in range(size)])
   def refresh(actor):
    self.hits.append(actor)
    self.store.SetIntValue(actor,'MME.Prompt.Ready',1)
   self.ns['RefreshCurrent']=refresh
   self.now=100
   self.hits.clear()
   self.ns['ObserveFrom'](party,'initialize')
   self.assertCountEqual(self.hits,party)
   self.now=180
   self.hits.clear()
   for _ in range(4):
    before=len(self.hits)
    self.ns['ObserveFrom'](party,'scheduled')
    self.assertLessEqual(len(self.hits)-before,(size+3)//4)
   self.assertCountEqual(self.hits,party)
   self.hits.clear()
   self.ns['ObserveFrom'](party,'direct')
   self.assertCountEqual(self.hits,party)
 def test_crowded_room_staggers_routine_checks_but_reacts_immediately(self):
  party=ActorSnapshot([self.player,object(),object(),object()])
  def refresh(actor):
   self.hits.append(actor)
   self.store.SetIntValue(actor,'MME.Prompt.Ready',1)
  self.ns['RefreshCurrent']=refresh
  for now,expected in [(100,list(party)),(105,[]),(115,[party[3]]),(120,[party[2]]),(125,[party[1]]),(130,[party[0]])]:
   self.now=now
   self.hits.clear()
   self.ns['ObserveFrom'](party,'capacity')
   self.assertEqual(self.hits,expected)
  self.ns['Invalidate'](party[1])
  self.hits.clear()
  self.ns['ObserveFrom'](party,'scheduled')
  self.assertEqual(self.hits,[party[1]])
 def test_batch_reads_config_once_and_skips_disabled_actors(self):
  actors=[self.player,object()]
  seen=[];reads=[]
  store=self.store
  store.FormListAdd=lambda a,k,v,dup:seen.append(v)
  self.ns.update(RefreshConfig=lambda:reads.append(True),RefreshCurrent=lambda a:self.hits.append(a))
  exec(translate('ObserveFrom','nearby,caller',SOURCE),self.ns)
  exec(translate('Observe','nearby',SOURCE),self.ns)
  for enabled in (0,1):
   store.SetIntValue(None,'MME.Prompt.Enabled',enabled)
   self.ns['Observe'](actors)
   self.assertEqual(self.hits,actors if enabled else [])
  self.assertEqual(len(reads),2)
  self.assertEqual(seen,actors)
 def test_drinking_does_not_grant_maid_lore(self):
  bridge=self.ns['MMEAlertsSkyrimNet']
  bridge.RecentMilkDrinkerPrompt=lambda a:'true'
  bridge.ConfirmedMaidLore=lambda a:self.fail("non-maid lore lookup")
  self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.Recent'),1)
  self.assertEqual(self.store.GetStringValue(self.player,'MME.Prompt.Lore'),'')
 def test_scene_ends_between_role_and_guidance(self):
  calls=[]
  def role(actor):
   calls.append(actor)
   return 'drinker' if len(calls)==1 else ''
  self.ns['MMEAlertsSkyrimNet'].BreastfeedingPromptRole=role
  self.ns['MMEAlertsSkyrimNet'].GuidanceForRole=lambda actor,r:r+' guidance' if r else ''
  for expected in ('drinker',''):
   self.ns['Refresh'](self.player)
   self.assertEqual(self.store.GetStringValue(self.player,'MME.Prompt.Role'),expected)
   self.assertEqual(self.store.GetStringValue(self.player,'MME.Prompt.Guidance'),expected+' guidance' if expected else '')
  self.assertEqual(calls,[self.player,self.player])
 def test_optional_absent_and_disabled_fail_closed(self):
  self.present=False;self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.Ready'),0);self.assertEqual(self.hits,[])
  self.present=True;self.enabled=0;self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetIntValue(None,'MME.Prompt.Enabled'),0);self.assertEqual(self.hits,[])
 def test_gear_survives_refresh_but_clears_when_no_longer_worn(self):
  key='MME.Prompt.Armor'
  self.store.SetStringValue(self.player,key,'Old coat')
  def describe(actor):
   self.assertEqual(self.store.GetStringValue(actor,key),'Old coat')
   self.store.SetIntValue(actor,'MME.Prompt.StateEnabled',1)
   self.store.SetStringValue(actor,'MME.Prompt.PendingArmor','New coat')
  self.ns['GetActorState']=describe
  self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetStringValue(self.player,key),'New coat')
  self.ns['GetActorState']=lambda actor:None
  self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetStringValue(self.player,key,''),'')
 def test_load_during_publication_invalidates(self):
  self.store.SetIntValue(None,'MME.Prompt.Epoch',9)
  self.ns['GetActorState']=lambda a:self.store.SetIntValue(None,'MME.Prompt.Epoch',10)
  self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.Ready'),0)
 def test_older_refresh_cannot_erase_newer_committed_role(self):
  entered=[False];committed=[]
  self.ns['MMEAlertsSkyrimNet'].BreastfeedingPromptRole=lambda a:'source'
  self.ns['MMEAlertsSkyrimNet'].GuidanceForRole=lambda a,r:'feeder guidance'
  def overlap(actor):
   if not entered[0]:
    entered[0]=True
    self.ns['Refresh'](actor)
    committed.append(self.store.GetIntValue(actor,'MME.Prompt.Ready'))
  self.ns['GetActorState']=overlap
  self.ns['Refresh'](self.player)
  self.assertEqual([1],committed)
  self.assertEqual(1,self.store.GetIntValue(self.player,'MME.Prompt.Ready'))
  self.assertEqual('source',self.store.GetStringValue(self.player,'MME.Prompt.Role'))
  self.assertEqual('feeder guidance',self.store.GetStringValue(self.player,'MME.Prompt.Guidance'))
 def test_stale_locally_composed_role_cannot_overwrite_newer_role(self):
  entered=[False];role=['source']
  self.ns['MMEAlertsSkyrimNet'].BreastfeedingPromptRole=lambda a:role[0]
  self.ns['MMEAlertsSkyrimNet'].GuidanceForRole=lambda a,r:r+' guidance'
  def overlap(actor):
   if not entered[0]:
    entered[0]=True;role[0]='drinker';self.ns['Refresh'](actor)
  self.ns['GetActorState']=overlap
  self.ns['Refresh'](self.player)
  self.assertEqual('drinker',self.store.GetStringValue(self.player,'MME.Prompt.Role'))
  self.assertEqual('drinker guidance',self.store.GetStringValue(self.player,'MME.Prompt.Guidance'))
 def test_fresh_actor_identity_and_editable_lore(self):
  self.store.SetIntValue(None,'MME.Prompt.Epoch',9);self.maid.add(self.player);self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.IsMaid'),1)
  self.assertEqual(self.store.GetStringValue(self.player,'MME.Prompt.Lore'),'edited lore')
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.Epoch'),9)
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.Ready'),1)
  self.maid.clear();self.ns['Refresh'](self.player)
  self.assertEqual(self.store.GetIntValue(self.player,'MME.Prompt.IsMaid'),0)
  self.assertEqual(self.store.GetStringValue(self.player,'MME.Prompt.Lore'),'')

if __name__=='__main__':unittest.main()
