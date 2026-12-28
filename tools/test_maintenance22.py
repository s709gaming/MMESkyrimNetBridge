"""Execute maintenance preview, fallback and bounded prompt refresh code."""
from pathlib import Path
from types import SimpleNamespace as NS
import re,unittest
from test_tentacle_tiers import translate, ActorSnapshot
R=Path(__file__).resolve().parents[1]
A=(R/'Source/Scripts/MMEActorPromptState.psc').read_text(encoding='utf-8')
V=(R/'Source/MMECompatibilityOverrides/MilkLactacidScr.psc').read_text(encoding='utf-8')
D=(R/'Source/Scripts/MMEDwemerBlacksmithDialogue.psc').read_text(encoding='utf-8')
def load(name,args,source,ns):
 source=re.sub(r'(?m)^\s*MMELog\.[^\n]+','',source)
 source=source.replace('sslBaseVoice voice =','Actor voice =').replace('Armor wornArmor =','Actor wornArmor =')
 exec(translate(name,args,source),ns)

class ArmorChecks(unittest.TestCase):
 def test_old_stacks_reject_empty_or_unknown_armor(self):
  src=(R/'Source/Scripts/MMEArmorScript.psc').read_text()
  ns={}
  load('FindArmorNameSafe','armorName,entries',src,ns)
  find=ns['FindArmorNameSafe']
  self.assertEqual(-1,find('Suit',None))
  entries=ActorSnapshot(['Empty','Suit',''])
  for name in ('Empty','empty','','Unknown'):
   self.assertEqual(-1,find(name,entries))
  self.assertEqual(1,find('Suit',entries))
 def test_due_check_clears_before_callback_and_honors_next_deadline(self):
  src=(R/'Source/Scripts/MMEAlertsController.psc').read_text()
  calls=[]
  def check(actor):
   self.assertEqual(ns['NextArmorCheck'],0)
   calls.append(actor)
   ns['NextArmorCheck']=self.now+3
  ns=dict(Utility=NS(GetCurrentRealTime=lambda:self.now),Game=NS(GetPlayer=lambda:'player'),
          MMEArmorScript=NS(CheckPlayerArmorNow=check),NextArmorCheck=10)
  code=translate('CheckDuePlayerArmor','',src).replace('    now =','    global NextArmorCheck\n    now =')
  ns['MMELog']=NS(Diagnostic=lambda _:None)
  exec(code,ns)
  for self.now,n in ((9,0),(10,1),(10.5,1),(13.5,2)):
   ns['CheckDuePlayerArmor']()
   self.assertEqual(calls,['player']*n)

class PromptRetries(unittest.TestCase):
 def setUp(self):
  self.now=10.0
  self.pending=[];self.attempts=[];self.done=[];self.busy=set();self.wakes=[]
  deadlines={}
  def add(owner,key,target,duplicates):
   if duplicates or target not in self.pending:self.pending.append(target)
  def begin(target):
   self.attempts.append(target)
   return -1 if target in self.busy else 1
  storage=NS(GetIntValue=lambda actor,key,d:int(actor in self.done),FormListAdd=add,FormListCount=lambda *_:len(self.pending),
   FormListShift=lambda *_:self.pending.pop(0) if self.pending else None,
   SetFloatValue=lambda owner,key,value:deadlines.update({key:value}),
   GetFloatValue=lambda owner,key,default:deadlines.get(key,default),
   UnsetFloatValue=lambda owner,key:deadlines.pop(key,None))
  controller=NS(ScheduleNextUpdate=lambda:self.wakes.append(self.now))
  self.ns=dict(StorageUtil=storage,Utility=NS(GetCurrentRealTime=lambda:self.now),
   Game=NS(GetFormFromFile=lambda *_:controller),RefreshConfig=lambda:None,RefreshOwned=self.done.append,
   MMEExtensionsNative=NS(BeginActorPromptRefresh=begin,EndActorPromptRefresh=lambda *_:0))
  source=A.replace('MMEAlertsController controller =','Actor controller =').replace(' as MMEAlertsController','')
  for fn,args in [('QueueRefreshRetry','target'),('NextRetry',''),('DrainRefreshRetries',''),('Refresh','target'),('RefreshCurrent','target')]:
   load(fn,args,source,self.ns)
  self.queue=self.ns['QueueRefreshRetry'];self.drain=self.ns['DrainRefreshRetries'];self.due=self.ns['NextRetry']
 def test_later_and_duplicate_requests_keep_first_deadline(self):
  self.queue('a')
  self.now=10.125
  self.queue('b');self.queue('a')
  self.assertEqual(10.25,self.due())
  self.assertEqual([10.0],self.wakes)
  self.now=10.25
  self.drain();self.drain()
  self.assertEqual(['a','b'],self.done)
  self.assertEqual(0,self.due())
 def test_early_updates_leave_the_queue_alone(self):
  self.queue('a')
  self.now=10.249
  self.drain();self.drain()
  self.assertEqual([],self.attempts)
  self.assertEqual(['a'],self.pending)
  self.assertEqual(10.25,self.due())
 def test_busy_actor_can_retry_only_once_per_deadline(self):
  self.busy.add('a');self.queue('a')
  for count in (1,2):
   self.now+=0.25
   for _ in range(2):
    self.drain()
    self.assertEqual(['a']*count,self.attempts)
   self.assertEqual(['a'],self.pending)
   self.assertEqual(self.now+0.25,self.due())
  self.busy.clear();self.now+=0.25
  self.drain();self.drain()
  self.assertEqual(['a'],self.done)
  self.assertEqual([],self.pending)
  self.assertEqual(0,self.due())
 def test_batches_of_four_keep_a_deadline_without_requeues(self):
  for target in 'abcdefghi':self.queue(target)
  for count in (4,8,9):
   self.now+=0.25
   self.drain();self.drain()
   self.assertEqual(list('abcdefghi'[:count]),self.done)
   self.assertEqual(self.now+0.25 if count<9 else 0,self.due())
 def test_busy_actor_goes_behind_waiting_actors(self):
  self.busy.add('a')
  for target in 'abcdef':self.queue(target)
  self.now+=0.25;self.drain()
  self.assertEqual(list('abcd'),self.attempts)
  self.assertEqual(list('efa'),self.pending)
  self.busy.clear();self.now+=0.25;self.drain()
  self.assertEqual(list('bcdefa'),self.done)
  self.assertEqual(0,self.due())
 def test_new_work_during_refresh_waits_for_next_batch(self):
  def refresh(target):
   self.done.append(target)
   if target=='a':self.queue('b')
  self.ns['RefreshOwned']=refresh
  self.queue('a');self.now+=0.25;self.drain();self.drain()
  self.assertEqual(['a'],self.done)
  self.assertEqual(['b'],self.pending)
  self.assertEqual(10.5,self.due())
  self.now=10.5;self.drain()
  self.assertEqual(['a','b'],self.done)
  self.assertEqual(0,self.due())

class Tests(unittest.TestCase):
 def test_pending_updates_use_one_writer_and_one_immediate_replay(self):
  state={'token':0,'busy':False,'dirty':False};owned=[];retry=[]
  def begin(actor):
   if state['busy']:state['dirty']=True;return 0
   state.update(busy=True,token=state['token']+1);return state['token']
  def end(actor,token,replay):
   if state['dirty'] and replay:state['dirty']=False;return 1
   result=2 if state['dirty'] else 0;state.update(busy=False,dirty=False);return result
  ns=dict(MMEExtensionsNative=NS(BeginActorPromptRefresh=begin,EndActorPromptRefresh=end),QueueRefreshRetry=lambda a:retry.append(a))
  def compose(actor):
   owned.append(actor);ns['RefreshCurrent'](actor)
  ns['RefreshOwned']=compose;load('RefreshCurrent','target',A,ns)
  ns['RefreshCurrent']('actor')
  self.assertEqual(['actor','actor'],owned);self.assertEqual(['actor'],retry);self.assertFalse(state['busy'])
 def test_stale_native_release_does_not_schedule_new_load_work(self):
  composed=[];retry=[]
  ns=dict(MMEExtensionsNative=NS(BeginActorPromptRefresh=lambda a:1,EndActorPromptRefresh=lambda *a:-1),RefreshOwned=lambda a:composed.append(a),QueueRefreshRetry=lambda a:retry.append(a))
  load('RefreshCurrent','target',A,ns);ns['RefreshCurrent']('actor');self.assertEqual(['actor'],composed);self.assertEqual([],retry)
 def test_preview_has_no_item_resolution_and_checks_cached_types(self):
  native=[0];protected=[False];locked=[False]
  def classify(*a):self.assertIsNone(a[-1]);return 0
  ns=dict(Quest=NS(GetQuest=lambda q:object()),Game=NS(GetPlayer=lambda:'player'),GetEligibilityFailure=lambda *a:'',GetWornBodyArmor=lambda a:'armor',
   MMEExtensionsNative=NS(GetWornItemAttachmentClass=lambda *a:native[0]),MMETimedArmorLock=NS(IsLocked=lambda a:locked[0],GetLockedArmor=lambda a:'armor'),
   MMEArmorScript=NS(ClassifyArmor=classify,GetMMEArmorProtectionReason=lambda *a:'protected' if protected[0] else ''))
  load('GetLiveServiceState','blacksmith',D,ns)
  self.assertEqual(1,ns['GetLiveServiceState']('smith'));native[0]=4;self.assertEqual(2,ns['GetLiveServiceState']('smith'))
  native[0]=2;self.assertEqual(3,ns['GetLiveServiceState']('smith'));native[0]=0;locked[0]=True;self.assertEqual(3,ns['GetLiveServiceState']('smith'))
  locked[0]=False;protected[0]=True;self.assertEqual(3,ns['GetLiveServiceState']('smith'))
  preview=D.split('Int Function GetLiveServiceState(',1)[1].split('EndFunction',1)[0]
  self.assertNotRegex(preview,r'MMEDwemerAttachment\.(Has|Identity|Request)|Utility\.Wait')
 def test_missing_sexlab_voice_uses_shared_fallback_only(self):
  fallback=[];voice=[]
  ns=dict(MMEReactionSounds=NS(Enabled=lambda key:True),MMEExtPlayVoiceFallback=lambda *a:fallback.append(a),StorageUtil=NS(UnsetIntValue=lambda *a:None),Utility=NS(RandomInt=lambda *a:80))
  load('MMEExtPlayVoiceSafe','MilkQ,akTarget',V,ns)
  ns['MMEExtPlayVoiceSafe'](NS(SexLab=None),'actor')
  ns['MMEExtPlayVoiceSafe'](NS(SexLab=NS(PickVoice=lambda a:None)),'actor')
  ns['MMEExtPlayVoiceSafe'](NS(SexLab=NS(PickVoice=lambda a:NS(Moan=lambda *a:voice.append(a)))),'actor')
  ns['MMEReactionSounds'].Enabled=lambda key:False
  ns['MMEExtPlayVoiceSafe'](NS(SexLab=None),'actor')
  self.assertEqual(2,len(fallback));self.assertEqual([('actor',80,False)],voice)
 def test_fallback_suppression_is_not_a_failure(self):
  alarms=[];result=[0]
  ns=dict(MMEReactionSounds=NS(PlayNewMilkMaidMoan=lambda a:result[0]),MMEExtVoiceFailure=lambda *a:alarms.append(a),StorageUtil=NS(UnsetIntValue=lambda *a:None))
  load('MMEExtPlayVoiceFallback','akTarget,reason',V,ns)
  ns['MMEExtPlayVoiceFallback']('actor','no voice');self.assertEqual([],alarms)
  result[0]=-1;ns['MMEExtPlayVoiceFallback']('actor','no voice');self.assertEqual(1,len(alarms))
 def test_legacy_conversion_property_and_early_preview_contract(self):
  self.assertIn('MilkQUEST Property MilkQ Auto',V)
  wrapper=(R/'Source/Scripts/MMEBlacksmithDialogue.psc').read_text(encoding='utf-8').split('Function Fragment_RefreshBlacksmithArmorState(',1)[1].split('EndFunction',1)[0]
  self.assertLess(wrapper.index('MMEDwemerBlacksmithDialogue.SetDialogueState'),wrapper.index('Parent.Fragment_00'))
  self.assertIn('MME Vendor Timing',wrapper)
if __name__=='__main__':unittest.main()
