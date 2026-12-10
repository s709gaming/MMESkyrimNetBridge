"""Exercise the pilot menu, settings contract and forced-selection routes."""
from pathlib import Path
import unittest
from test_feeding_choices import BASE, ROOT, CHOICES, read

class Pilot(unittest.TestCase):
    def test_controls_share_one_owner(self):
        menu=read(BASE/"MMEAlertsMCM.psc")
        for event in ("OnOptionMenuAccept","OnOptionMenuOpen","OnOptionDefault","OnOptionHighlight"):
            body=menu.split("Event "+event+"(",1)[1].split("EndEvent",1)[0]
            self.assertIn("option == feedingAnimationOption",body)
        self.assertIn("MMEFeedingChoice.SetMode(modes[index])",menu)
        self.assertIn("MMEFeedingChoice.SetMode(\"Random\")",menu)
        self.assertNotIn('"breastfeedingAnimation"',menu)
        owner=read(BASE/"MMEFeedingChoice.psc")
        self.assertLess(owner.index('Return "invalid"'),owner.index("JsonUtil.SetStringValue"))
        self.assertIn('If !JsonUtil.Save',owner)
        self.assertIn('MMELog.MasterDiagnostic',owner)

    def test_forced_failure_precedes_backend_start(self):
        for root in (ROOT,CHOICES/"sexlab-pplus"):
            src=read(root/"Source/Scripts/MMESexLabBreastfeedingBackend.psc")
            guard=src.index("If picked < 0\n        Return -1")
            self.assertLess(guard,src.index("NewThread("))
        for root in (ROOT,CHOICES/"ostim-only"):
            src=read(root/"Source/Scripts/MMEOStimIntegration.psc")
            self.assertLess(src.index("If exact !="),src.index("OLibrary.GetRandomScene"))
            self.assertIn("FindActionForActorAndTarget(exact, 0, 1, actionType)",src)
            self.assertIn('Return candidates[Utility.RandomInt(0, count - 1)]',src)
            self.assertIn('OStim accepted | request=',src)

if __name__=="__main__":
    unittest.main()
