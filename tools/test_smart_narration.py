"""Check actual Papyrus routing with fake settings, clock and SkyrimNet."""
import unittest
from pathlib import Path
from types import SimpleNamespace as NS
from test_tentacle_tiers import translate, Memory

SOURCE = Path(__file__).resolve().parents[1] / 'Source/Scripts'
BRIDGE = (SOURCE/'MMEAlertsSkyrimNet.psc').read_text(encoding='utf-8-sig')
SETTINGS = '/MMEAlerts/Settings'


class Actor(str):
    def IsDead(self): return False
    def Is3DLoaded(self): return True


class SmartTests(unittest.TestCase):
    def setUp(self):
        self.settings = Memory()
        self.calls = []
        self.actor = Actor('Hulda')
        self.milk = 3
        self.status = 0
        self.player = Actor('Player')
        ns = dict(IsExtensionsEnabled=lambda:True, IsAvailable=lambda:True,
                  Game=NS(GetPlayer=lambda:self.player),
                  MMEActorPromptState=NS(GetFullnessState=lambda actor:self.milk),
                  MMESkyrimNetVoiceControls=NS(DialogueBusy=lambda:False),
                  MMEDialogueKnowledge=NS(SelfSpeaker=lambda who:None if who is self.player else who,
                                          Append=lambda fact,actor:fact),
                  Utility=NS(GetCurrentRealTime=lambda:100), JsonUtil=self.settings,StorageUtil=self.settings,
                  SkyrimNetApi=NS(DirectNarration=lambda *args:self.calls.append(args) or self.status),
                  MMELog=NS(Alarm=lambda line:None))
        exec(translate('DeliverSmart', 'who, priority, content', BRIDGE), ns)
        self.send = ns['DeliverSmart']

    def test_defaults_live_state_and_shared_cooldown(self):
        self.assertFalse(self.send(self.actor,1,'drink'))
        self.milk = 2
        self.assertFalse(self.send(self.actor,2,'half'))
        self.assertFalse(self.send(self.actor,3,'full'))
        self.settings.SetIntValue(SETTINGS,'enableMilkHalfFullNarration',1)
        self.milk = 4
        self.assertFalse(self.send(self.actor,2,'half'))
        self.assertTrue(self.send(self.actor,3,'full'))
        self.assertFalse(self.send(self.player,3,'full'))
        self.assertTrue(self.send(self.player,4,'strip'))
        self.assertEqual(self.calls,[('full',self.actor,self.player),('strip',None,self.player)])

    def test_user_preferences_and_no_cooldown_on_failure(self):
        self.settings.SetIntValue(SETTINGS,'enableNPCDrinkNarration',1)
        self.assertFalse(self.send(self.player,1,'drink'))
        self.status = 'rejected'
        self.settings.SetIntValue(SETTINGS,'enableSmartNarration',0)
        self.assertFalse(self.send(self.actor,1,'drink'))
        self.settings.SetIntValue(SETTINGS,'enableSmartNarration',1)
        self.assertFalse(self.send(self.actor,1,'drink'))
        self.status = 0
        self.assertTrue(self.send(self.actor,1,'drink'))
        self.assertFalse(self.send(self.actor,1,'duplicate'))
        self.settings.SetIntValue(SETTINGS,'enablePlayerDrinkNarration',1)
        self.assertTrue(self.send(self.player,1,'drink'))
        self.assertEqual(self.calls[-1],('drink',None,None))

    def test_independent_history_and_fresh_callback(self):
        npc = BRIDGE.split('Function NarrateNPCMilkDrink(',1)[1].split('EndFunction',1)[0]
        self.assertLess(npc.index('RegisterShortLivedEvent('),npc.index('enableNPCDrinkNarration'))
        self.assertIn('!diagnosticTest && JsonUtil.GetIntValue(settingsFile, "enableSkyrimNetMilkDrinks"',npc)
        controller = (SOURCE/'MMEAlertsController.psc').read_text()
        callback = controller.split('Event OnSmartNarration(',1)[1].split('EndEvent',1)[0]
        self.assertLess(callback.index('GetMovementSlapSession'),callback.index('ClaimSmartNarration'))
        self.assertLess(callback.index('ClaimSmartNarration'),callback.index('DeliverSmart'))
        self.assertNotIn('RegisterForUpdate', callback)
        for path in ('NarrateMilkFull','NarrateMilkHalfFull','NarrateNPCMilkDrink','NarratePlayerMilkDrink','NarrateArmorStrip'):
            body = BRIDGE.split('Function '+path+'(',1)[1].split('EndFunction',1)[0]
            self.assertLess(body.index('QueueSmart('),body.index('DirectNarration('))
            self.assertNotIn('Utility.Wait(',body)


if __name__ == '__main__':
    unittest.main()
