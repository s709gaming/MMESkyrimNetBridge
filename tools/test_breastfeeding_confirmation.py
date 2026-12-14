"""Automatic Skyrim.Net dispatch retains commit checks without opening UI."""
from pathlib import Path
from types import SimpleNamespace as NS
import unittest
from test_tentacle_tiers import translate
R=Path(__file__).resolve().parents[1]
SOURCE=(R/'Source/Scripts/MMESkyrimNetVoiceControls.psc').read_text()
class Dispatch(unittest.TestCase):
 def test_retired_entry_point_never_opens_ui(self):
  for eligible in (True,False):
   ns={'CanCommitConfirmedBreastfeeding':lambda *a:eligible}
   exec(translate('ConfirmPlayerBreastfeeding','milkSource, drinker',SOURCE),ns)
   for pair in [('Maid','Player'),('Player','Maid'),('Maid','NPC')]:
    self.assertEqual(ns['ConfirmPlayerBreastfeeding'](*pair),eligible)
 def test_validation_precedes_both_routes(self):
  body=SOURCE.split('Function StartBreastfeedingMilkShare(',1)[1].split('EndFunction',1)[0]
  self.assertNotIn('ConfirmPlayerBreastfeeding(',body)
  gate=body.index('CanCommitConfirmedBreastfeeding(milkSource, drinker)')
  for call in ('service.StartBreastfeeding(', 'service.StartSexLabBreastfeeding('):self.assertLess(gate,body.index(call))
  self.assertNotIn('.Show()',body)
 def test_spoken_offer_takes_priority_until_cleanup(self):
  controller=(R/'Source/Scripts/MMEPatronEncounterController.psc').read_text()
  ns=dict(RequestBusy=True,ClickListener='Danica',ClickPlayer='Player',HasActor=lambda actor:False)
  exec(translate('InOffer','firstActor, secondActor',controller),ns)
  worker=NS(InOffer=ns['InOffer'])
  src=SOURCE.replace('MMEPatronEncounterController ','')
  exec(translate('PatronOfferInProgress','milkSource, drinker',src),ns)
  guard=ns['PatronOfferInProgress']
  for first,second in [(worker,None),(None,worker),(None,None)]:
   ns.update(MMEPatronEncounterAPI=NS(Get=lambda:first),MMEPatronEncounterCoordinator=NS(Second=lambda:second))
   ns.update(RequestBusy=True,HasActor=lambda actor:False)
   for pair in [('Player','Danica'),('Danica','Player'),('Danica','Other'),('Other','Player')]:
    self.assertEqual(guard(*pair),worker in (first,second))
   self.assertFalse(guard('Other','Another'))
   ns.update(RequestBusy=False,HasActor=lambda actor:actor=='Danica')
   self.assertEqual(guard('Player','Danica'),worker in (first,second))
   ns.update(HasActor=lambda actor:False)
   self.assertFalse(guard('Player','Danica'))
  body=SOURCE.split('Function StartBreastfeedingMilkShare(',1)[1].split('EndFunction',1)[0]
  skip=body.split('If PatronOfferInProgress(milkSource, drinker)',1)[1].split('EndIf',1)[0]
  self.assertIn('MMELog.MasterDiagnostic(',skip)
  self.assertIn('Return',skip)
  self.assertLess(body.index('If PatronOfferInProgress('),body.index('If !CanCommitConfirmedBreastfeeding('))
 def test_master_cooldown_backend_and_actor_validation(self):
  for enabled,cooldown,backend,eligible in [(True,0,True,True),(False,0,True,True),(True,1,True,True),(True,0,False,True),(True,0,True,False)]:
   for ostim in (False,True):
    ns={'MMEAlertsController':NS(IsExtensionsEnabled=lambda:enabled),'JsonUtil':NS(GetIntValue=lambda *a:1),
        'GetBreastfeedingActionCooldownRemaining':lambda:cooldown,'MMEOStimBreastfeeding':NS(IsBreastfeedingEnabled=lambda:ostim and backend),
        'Quest':NS(GetQuest=lambda *a:object()),'MMESexLabBreastfeedingBackend':NS(IsAvailable=lambda *a:backend),
        'MMEOStimIntegration':NS(ValidatePairForCommit=lambda *a:eligible)}
    src=SOURCE.replace('new Actor[2]','[None,None]').replace(' as MilkQUEST','')
    exec(translate('CanCommitConfirmedBreastfeeding','milkSource, drinker',src),ns)
    self.assertEqual(ns['CanCommitConfirmedBreastfeeding']('Maid','Player'),enabled and cooldown==0 and backend and eligible)
 def test_action_visibility_recovers_and_both_directions_agree(self):
  for root in [R/'Source/Scripts',R/'fomod/choices/ostim-only/Source/Scripts']:
   script=(root/'MMEAlertsController.psc').read_text()
   state={};scheduled=[]
   clock=[100.0];settings={'lastBreastfeedingActionRealTime':95.0}
   ns=dict(IsExtensionsEnabled=lambda:True,Game=NS(GetPlayer=lambda:'player',GetModByName=lambda n:1),
           StorageUtil=NS(SetIntValue=lambda a,k,v:state.update({(a,k):int(v)})),
           SettingsFile='settings',ScheduleNextUpdate=lambda:scheduled.append(True),
           Utility=NS(GetCurrentRealTime=lambda:clock[0]),
           JsonUtil=NS(GetIntValue=lambda f,k,d:settings.get(k,d),GetFloatValue=lambda f,k,d:settings.get(k,d)))
   exec(translate('GetBreastfeedingActionCooldownRemaining','',SOURCE),ns)
   ns['MMESkyrimNetVoiceControls']=NS(GetBreastfeedingActionCooldownRemaining=ns['GetBreastfeedingActionCooldownRemaining'])
   code=translate('RefreshFeedingAction','reschedule=True',script.replace('ready as Int','ready'))
   exec(code.replace('    NextFeedingAction = 0.0','    global NextFeedingAction\n    NextFeedingAction = 0.0'),ns)
   def check(ready,deadline):
    ns['RefreshFeedingAction']()
    self.assertEqual(state['player','MME.Prompt.FeedingReady'],ready)
    self.assertAlmostEqual(ns['NextFeedingAction'],deadline)
   check(0,140)
   settings['lastBreastfeedingActionRealTime']=110
   clock[0]=140
   check(0,155)
   clock[0]=155
   check(1,0)
   clock[0]=10
   check(1,0)
   settings['enablePairedMilkingAction']=0
   check(0,0)
   self.assertEqual(len(scheduled),2)
   self.assertIn('candidate = NextFeedingAction - now',script)
   self.assertIn('Utility.GetCurrentRealTime() >= NextFeedingAction',script)
   self.assertIn('RefreshFeedingAction(False)',script.split('Event OnNativeLifecycle(')[1].split('EndEvent')[0])
   self.assertIn('The feeding is over.',(root/'MMEDebug.psc').read_text())
  for name in ['milk_share','drink_from_target']:
   rule=(R/'SkyrimNet/actions'/('mme_breastfeeding_'+name+'.yaml')).read_text().split('eligibilityRules:')[1]
   for token in ['"papyrus_util"','["GetIntValue", "player", "MME.Prompt.FeedingReady"]','expectedValue: 1','required: true']:
    self.assertIn(token,rule)
 def test_cooldown_rejection_has_one_trace_and_no_backend_call(self):
  src=SOURCE.replace('MMEDebug service =','service =').replace(' as MMEDebug','').replace('(cooldownRemaining as Int)','str(int(cooldownRemaining))')
  for enabled in (True,False):
   lines=[]
   ns=dict(MMELog=NS(IsDiagnosticEnabled=lambda:enabled,Diagnostic=lines.append),
           MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),JsonUtil=NS(GetIntValue=lambda *a:1),
           MMEOStimBreastfeeding=NS(GetActorName=lambda a:a if enabled else self.fail("name lookup with tracing off")),
           GetBreastfeedingActionCooldownRemaining=lambda:41.7)
   exec(translate('StartBreastfeedingMilkShare','milkSource,target,semanticIntent',src),ns)
   ns['StartBreastfeedingMilkShare']('player','guard','drink')
   self.assertEqual(len(lines),int(enabled))
   if enabled:
    for token in ['source=player','drinker=guard','41s']:self.assertIn(token,lines[0])
if __name__=='__main__':unittest.main()
