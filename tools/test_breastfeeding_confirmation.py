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
  for call in ('ostimService.StartBreastfeeding(', 'service.StartSexLabBreastfeeding('):self.assertLess(gate,body.index(call))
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
if __name__=='__main__':unittest.main()
