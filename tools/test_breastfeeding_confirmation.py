"""SkyrimNet requires player consent and yields to an active conversation."""
from pathlib import Path
from types import SimpleNamespace as NS
import unittest
from test_tentacle_tiers import translate
R=Path(__file__).resolve().parents[1]
SOURCE=(R/'Source/Scripts/MMESkyrimNetVoiceControls.psc').read_text()
class Dispatch(unittest.TestCase):
 def test_player_question_and_revalidation(self):
  state, questions = {}, []
  clock = [100.0]
  def run(source, drinker, answer=1, busy=False, eligible=True, load=False):
   generation = [7]
   def ask(line,labels):
    questions.append((line,labels))
    if load: generation[0]+=1
    return answer
   ns=dict(Game=NS(GetPlayer=lambda:'Player'),
     MMEExtensionsNative=NS(GetMovementSlapSession=lambda:generation[0]),
     Utility=NS(GetCurrentRealTime=lambda:clock[0]), DialogueBusy=lambda:busy,
     StorageUtil=NS(**{f'Get{k}Value':lambda a,k,d:state.get(k,d) for k in ('Float','Int')},
                    **{f'Set{k}Value':lambda a,k,v:state.update({k:v}) for k in ('Float','Int')}),
     PatronOfferInProgress=lambda *a:False,CanCommitConfirmedBreastfeeding=lambda *a:eligible,
     MMEForcedMilkDrink=NS(GetActorName=lambda a:a), MMELocalization=NS(Text=lambda t:t),
     MMENarrationText=NS(Render=lambda t,k,a:t.replace('{actor}',a)),MMEVendorRecipients=NS(Ask=ask),
     ConsentAlarm=lambda *a:None,MMELog=NS(MasterDiagnostic=lambda *_:None))
   code=SOURCE.replace("new String[2]","[None,None]").replace("String question\n","String question = None\n").replace("+ answer", "+ str(answer)")
   exec(translate('ConfirmPlayerBreastfeeding','milkSource, drinker',code),ns)
   return ns['ConfirmPlayerBreastfeeding'](source,drinker)
  self.assertTrue(run('Maid','NPC'))
  self.assertFalse(run('Maid','Player',busy=True))
  self.assertFalse(questions)
  self.assertFalse(run('Maid','Player',answer=0))
  self.assertEqual(questions,[('Drink milk directly from Maid?', ['No','Yes'])])
  self.assertFalse(run('Player','Maid'))
  self.assertEqual(len(questions),1)
  clock[0]+=15
  self.assertTrue(run('Player','Maid'))
  self.assertEqual(questions[-1][0],'Let Maid drink milk directly from you?')
  self.assertTrue(run('Maid','Player'))
  self.assertFalse(run('Maid','Player',load=True))
  self.assertFalse(run('Maid','Player',eligible=False))
  for answer in (-7,-6,-1,2):
   self.assertFalse(run('Player','Maid',answer=answer))
 def test_validation_precedes_both_routes(self):
  body=SOURCE.split('Function StartBreastfeedingMilkShare(',1)[1].split('EndFunction',1)[0]
  gate=body.index('ConfirmPlayerBreastfeeding(milkSource, drinker)')
  self.assertLess(body.index('If DialogueBusy()'),gate)
  self.assertLess(body.index('CanCommitConfirmedBreastfeeding('),gate)
  for call in ('service.StartBreastfeeding(', 'service.StartSexLabBreastfeeding('):
   self.assertLess(gate,body.index(call))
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
   ns=dict(UI=NS(IsMenuOpen=lambda _:False),IsExtensionsEnabled=lambda:True,Game=NS(GetPlayer=lambda:'player',GetModByName=lambda n:1),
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
   ns['UI'].IsMenuOpen=lambda _:True
   check(0,0)
   ns['UI'].IsMenuOpen=lambda _:False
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
