"""Run the production preparation facade against engine/ownership boundaries.
Real furniture/idle interruption is verified in Skyrim, not simulated as success.
"""
from pathlib import Path
from types import SimpleNamespace as NS
import re,unittest
from test_tentacle_tiers import translate
SOURCE=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEActorPreparation.psc').read_text()
class Store:
 def __init__(self):self.v={};self.actors=[]
 def GetStringValue(self,a,k,d=''):return self.v.get((a,k),d)
 GetIntValue=GetStringValue
 def SetStringValue(self,a,k,v):self.v[a,k]=v
 SetIntValue=SetStringValue
 def UnsetIntValue(self,a,k):self.v.pop((a,k),None)
 UnsetStringValue=UnsetIntValue
 def FormListAdd(self,a,k,v,*args):
  if v not in self.actors:self.actors.append(v)
 def FormListRemove(self,a,k,v,*args):
  if v in self.actors:self.actors.remove(v)
 def FormListCount(self,*args):return len(self.actors)
 def FormListGet(self,a,k,i):return self.actors[i]
class Actor:
 def __init__(self):self.sit=0;self.block='';self.package=False;self.evaluated=0;self.sleep=0;self.scene=None;self.dialogue=False
 def GetSleepState(self):return self.sleep
 def GetCurrentScene(self):return self.scene
 def IsInDialogueWithPlayer(self):return self.dialogue
 def GetSitState(self):return self.sit
 def EvaluatePackage(self):self.evaluated+=1
class Preparation(unittest.TestCase):
 def setUp(self):
  self.actor=Actor();self.store=Store();self.owners={};self.pending={};self.calls=[];self.cancelled=[];self.alarms=[]
  def acquire(a,o):
   if a in self.owners:return False
   self.owners[a]=o;return True
  def release(a,o):
   if self.owners.get(a)==o:self.owners.pop(a)
  def block(a,aggressive,expected=''):
   owner=self.owners.get(a,'')
   if a.block:return a.block
   if owner and owner!=expected and not (aggressive and owner.startswith('DrinkAnimation.')):return 'owned'
   if a.sit and not aggressive:return 'sitting'
   return ''
  def begin(a,aggressive):
   n=len(self.calls)+1;self.calls.append((a,aggressive));self.pending[n]=0;return n
  def cancel(a,o,*args):self.cancelled.append(o);release(a,o)
  self.ns=dict(Alarm=lambda *a:self.alarms.append(a),StorageUtil=self.store,Quest=NS(GetQuest=lambda *a:None),Game=NS(GetPlayer=lambda:None,GetFormFromFile=lambda *a:'hold'),
   MMELog=NS(IsDiagnosticEnabled=lambda:False,MasterDiagnostic=lambda *a:None),MMEShoutBreastfeedingBridge=NS(Alarm=lambda *a:self.alarms.append(a)),
   MMEAnimationSafety=NS(GetPreparationBlockReason=lambda a,m,g:block(a,g),GetOwnedPreparationBlockReason=lambda a,m,o:block(a,True,o),GetOwner=lambda a:self.owners.get(a,''),IsBasicActivityOwner=lambda o:o.startswith('DrinkAnimation.'),TryAcquire=acquire,Release=release),
   ActorUtil=NS(AddPackageOverride=lambda a,*x:setattr(a,'package',True),RemovePackageOverride=lambda a,*x:setattr(a,'package',False)),
   MMEExtensionsNative=NS(BeginActorPreparation=begin,GetActorPreparationState=lambda n:self.pending.get(n,-1),ForgetActorPreparation=lambda n:self.pending.pop(n,None)),
   MMEMinorAnimations=NS(Cancel=cancel))
  source=re.sub(r'(?m)^([ \t]*)MMELog\.[^\n]+',lambda m:m[1]+'Noop()',SOURCE)
  self.ns['ClearPatronTravel']=lambda target: None
  source=re.sub(r'\bPackage (\w+)',r'Actor \1',source).replace(' as Package','')
  self.ns['Noop']=lambda:None
  self.ns['Alarm']=lambda *a:self.alarms.append(a)
  for name,args in [('OwnerKey',''),('RequestKey',''),('ActorsKey',''),('HoldPackage',''),('BlockReason',"target, aggressive=False, owner=''"),('Begin','target, owner, aggressive=False, standingOnly=False'),('GetReadiness','target, owner, request'),('CheckReadiness','target, owner, request, social'),('SocialContextBlock','target'),('Handoff','target, owner'),('Release',"target, owner, reason='finished'"),('Recover',''),('ReleaseFrameworkHold','target, owner'),('SocialBlockReason',"target, owner=''"),('BeginSocial','target, owner, preferStanding=False')]:exec(translate(name,args,source),self.ns)
 def test_aggressive_request_is_not_reported_ready_until_native_and_chair_clear(self):
  a=self.actor;a.sit=3;n=self.ns['Begin'](a,'test',True)
  self.assertEqual(self.calls,[(a,True)]);self.assertTrue(a.package)
  self.assertEqual(0,self.ns['GetReadiness'](a,'test',n))
  self.pending[n]=1;self.assertEqual(0,self.ns['GetReadiness'](a,'test',n))
  a.sit=0;self.assertEqual(1,self.ns['GetReadiness'](a,'test',n))
 def test_gentle_default_does_not_interrupt_seated_actor(self):
  self.actor.sit=3;self.assertEqual(0,self.ns['Begin'](self.actor,'test'));self.assertFalse(self.calls)
 def test_basic_drink_owner_cancelled_before_new_owner_acquired(self):
  self.owners[self.actor]='DrinkAnimation.Source';n=self.ns['Begin'](self.actor,'test',True)
  self.assertGreater(n,0);self.assertEqual(['DrinkAnimation.Source'],self.cancelled);self.assertEqual('test',self.owners[self.actor])
 def test_unknown_owner_and_framework_blocks_are_preserved(self):
  self.owners[self.actor]='other feature';self.assertEqual(0,self.ns['Begin'](self.actor,'test',True));self.assertFalse(self.cancelled)
  self.owners.clear()
  for block in ['combat','MME milking','SexLab active','OStim active','DD restrained']:
   self.actor.block=block;self.assertEqual(0,self.ns['Begin'](self.actor,'test',True))
  self.assertFalse(self.calls)
 def test_handoff_releases_cooperative_lock_but_keeps_ai_hold(self):
  self.ns['Begin'](self.actor,'test',True);self.ns['Handoff'](self.actor,'test')
  self.assertNotIn(self.actor,self.owners);self.assertTrue(self.actor.package)
 def test_cleanup_never_releases_someone_elses_hold(self):
  n=self.ns['Begin'](self.actor,'test',True);self.ns['Release'](self.actor,'wrong')
  self.assertTrue(self.actor.package);self.assertIn(n,self.pending)
  self.ns['Release'](self.actor,'test');self.assertFalse(self.actor.package);self.assertNotIn(n,self.pending)
 def test_stale_request_identity_is_rejected(self):
  n=self.ns['Begin'](self.actor,'test',True);self.pending[n]=1
  self.assertEqual(-1,self.ns['GetReadiness'](self.actor,'test',n+1))
 def test_native_request_failure_releases_our_state_and_alarms(self):
  self.ns['MMEExtensionsNative'].BeginActorPreparation=lambda *a:0
  self.assertEqual(0,self.ns['Begin'](self.actor,'test',True))
  self.assertFalse(self.actor.package);self.assertNotIn(self.actor,self.owners);self.assertTrue(self.alarms)
 def test_recovery_cleans_interrupted_preparations(self):
  a=Actor();self.ns['Begin'](self.actor,'first',True);self.ns['Begin'](a,'second',True);self.ns['Recover']()
  self.assertFalse(self.pending);self.assertFalse(self.store.actors);self.assertFalse(a.package or self.actor.package)
 def count_checks(self):
  calls=[]
  original=self.ns['BlockReason']
  def count(*args):
   calls.append(args)
   return original(*args)
  self.ns['BlockReason']=count
  return calls
 def test_standing_pair_checks_once_before_hold_and_once_on_readiness(self):
  a=self.actor
  checks=self.count_checks()
  n=self.ns['BeginSocial'](a,'social',True)
  self.assertEqual(len(checks),1)
  self.assertEqual(1,self.ns['CheckReadiness'](a,'social',n,True))
  self.assertEqual(len(checks),2)
  a.dialogue=True
  self.assertLess(self.ns['CheckReadiness'](a,'social',n,True),0)
  self.assertEqual(len(checks),2)
 def test_sitting_during_reservation_retries_once_with_guards(self):
  a=self.actor
  check=self.ns['BlockReason']
  checks=[]
  def sit(actor,aggressive,owner=''):
   checks.append(aggressive)
   actor.sit=2
   return check(actor,aggressive,owner)
  self.ns['BlockReason']=sit
  self.assertGreater(self.ns['BeginSocial'](a,'social',True),0)
  self.assertEqual([False,True,True],checks)
  self.assertEqual([(a,True)],self.calls)
 def test_no_seated_retry_after_another_scene_takes_over(self):
  def sit(actor,aggressive,owner=''):
   actor.sit=2
   actor.scene=object()
   return 'sitting'
  self.ns['BlockReason']=sit
  self.assertEqual(0,self.ns['BeginSocial'](self.actor,'social',True))
  self.assertFalse(self.calls or self.store.actors or self.owners)
 def test_interrupt_still_checks_before_and_after(self):
  self.actor.sit=3
  checks=self.count_checks()
  self.assertGreater(self.ns['BeginSocial'](self.actor,'social',True),0)
  self.assertEqual(len(checks),2)
 def test_blocked_standing_actor_keeps_existing_movement(self):
  self.actor.block='external'
  self.assertEqual(self.ns['BeginSocial'](self.actor,'social',True),0)
  self.assertFalse(self.store.actors)
  self.assertFalse(self.owners)
  self.assertEqual(self.actor.evaluated,0)
 def test_pending_social_request_still_checks_other_frameworks(self):
  a=self.actor;a.sit=2
  n=self.ns['BeginSocial'](a,'social',True)
  self.assertEqual(0,self.ns['CheckReadiness'](a,'social',n,True))
  a.block='external scene started'
  self.assertLess(self.ns['CheckReadiness'](a,'social',n,True),0)
  self.assertEqual(0,self.ns['GetReadiness'](a,'social',n))
 def test_social_can_cancel_only_a_known_activity(self):
  self.owners[self.actor]='DrinkAnimation.water'
  n=self.ns['BeginSocial'](self.actor,'social',True)
  self.assertGreater(n,0)
  self.assertEqual(['DrinkAnimation.water'],self.cancelled)
  self.assertEqual([(self.actor,True)],self.calls)
 def test_nearby_standing_reservation_needs_no_native_idle_exit(self):
  a=self.actor;n=self.ns['BeginSocial'](a,'social',True)
  self.assertGreater(n,0);self.assertEqual([],self.calls)
  self.assertEqual(1,self.ns['GetReadiness'](a,'social',n))
  a.sit=2;self.assertEqual(0,self.ns['GetReadiness'](a,'social',n))
  self.ns['Release'](a,'social');self.assertFalse(a.package);self.assertNotIn(a,self.owners)
 def test_social_seated_actor_allowed_then_waits_for_standing(self):
  a=self.actor;a.sit=3
  self.assertEqual('',self.ns['SocialBlockReason'](a))
  n=self.ns['BeginSocial'](a,'social');self.assertGreater(n,0)
  self.pending[n]=1;self.assertEqual(0,self.ns['GetReadiness'](a,'social',n))
  a.sit=0;self.assertEqual(1,self.ns['GetReadiness'](a,'social',n))
 def test_social_preserves_sleep_dialogue_scene_and_unknown_owner_blocks(self):
  a=self.actor
  for attr,value in [('sleep',3),('scene',object()),('dialogue',True)]:
   old=getattr(a,attr);setattr(a,attr,value)
   self.assertEqual(0,self.ns['BeginSocial'](a,'social'));setattr(a,attr,old)
  self.owners[a]='foreign';self.assertEqual(0,self.ns['BeginSocial'](a,'social'))
  self.assertFalse(self.calls)
 def test_approach_handoff_removes_package_but_retains_reservation_and_cleanup(self):
  a=self.actor;n=self.ns['BeginSocial'](a,'social')
  self.assertTrue(self.ns['ReleaseFrameworkHold'](a,'social'))
  self.assertFalse(a.package);self.assertEqual('social',self.owners[a]);self.assertIn(n,self.pending)
  self.ns['Release'](a,'social');self.assertNotIn(a,self.owners);self.assertNotIn(n,self.pending)
if __name__=='__main__':unittest.main()
