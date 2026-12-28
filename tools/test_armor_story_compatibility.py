"""Exercise legacy wrappers and guard the saved-call argument contract."""
from build_paths import assembler as papyrus_assembler
from pathlib import Path
import re
import sys
import shutil
import subprocess
import tempfile
from types import SimpleNamespace as NS
import unittest
from unittest.mock import Mock
from test_direct_prompt_state import Store
from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / 'Source/Scripts/MMEArmorIntroduction.psc').read_text()


class EquipStance(unittest.TestCase):
    """Run ordinary and protected stories through the shared pose and movement code."""
    def present(self, source='Automatic Equip', ready=True, draw=None, player=True, locked=False,
                trap=False, seen=False, blocked='', acquire=True, popup=True):
        events = []
        actor = Mock()
        actor.SetDontMove.side_effect = lambda hold:events.append('lock' if hold else 'unlock')
        storage = Store()
        storage.HasIntValue = storage.HasFloatValue
        storage.UnsetIntValue = storage.UnsetFloatValue
        safety = dict(StorageUtil=storage, MMEActorManagerAPI=Mock(), MMEFullnessState=Mock(),
                      GetStartBlockReason=lambda *_:blocked, ExternalResetBlockReason=lambda *_:'')
        guards = (ROOT/'Source/Scripts/MMEAnimationSafety.psc').read_text()
        for name,args in [('TryAcquire','target,owner'),('Owns','target,owner'),('Release','target,owner'),
                          ('GetOwner','target'),('GetResetBlockReason','target,milkController,owner')]:
            exec(translate(name,args,guards),safety)
        if not acquire:
            safety['TryAcquire'] = lambda *_:False

        def wait(seconds):
            nonlocal ready
            events.append(seconds)
            if draw:
                ready = True
                if draw == 'event':
                    env['ReleaseForDraw'](actor)

        env = dict(Game=NS(GetPlayer=lambda:actor if player else None), StorageUtil=storage,
                   StringUtil=NS(Find=str.find), Quest=NS(GetQuest=lambda _:None), Utility=NS(Wait=wait),
                   MMEAnimationSafety=NS(**safety), GetActorName=lambda _:'wearer', Report=lambda *_:None,
                   MMEExtensionsNative=NS(PlayerAttackReady=lambda _:player and ready, GetMovementSlapSession=lambda:1),
                   Debug=NS(SendAnimationEvent=lambda _,event:events.append(event)))
        animation = (ROOT/'Source/Scripts/MMEReactionAnimation.psc').read_text()
        animation = animation.replace(' + duration + ', ' + str(duration) + ')
        for name,args in [('StartPresentationKneelingResult','target,owner,requestLabel,diagnostic'),
                          ('Incidental','owner'),('YieldToAttack','target,owner'),('ReleaseForDraw','playerActor'),
                          ('GetMovementActorListKey',''),('GetPlayerMovementOwnerKey',''),
                          ('LockMovement','target,owner,requestLabel'),('UnlockMovement','target,owner,requestLabel'),
                          ('Finish','target,animationStarted,owner,duration,requestLabel,diagnostic'),
                          ('Reset','target,owner,requestLabel,diagnostic')]:
            exec(translate(name,args,animation),env)
        env.update(MMEReactionAnimation=NS(**env), MMELog=NS(IsDiagnosticEnabled=lambda:False),
                   MMETimedArmorLock=NS(IsLocked=lambda _:locked,GetDaysRemaining=lambda _:1,GetLockedArmor=lambda _:'item'),
                   MMEArmorScript=NS(GetArmorTypeLabel=lambda _:'Milking Armor', IsMMEMilkMaid=lambda *_:True),
                   HasSeenArmor=lambda *_:seen, IsSupportedClass=lambda _:True, MarkSeenArmor=lambda *_:events.append('seen'),
                   GetConfigFile=str, GetFallbackStory=str, GetStoryPool=lambda _:'first',
                   GetRepeatStoryPool=lambda _:'repeat', GetTrapStoryPool=lambda _:'trap',
                   MMEStoryPopup=NS(ShowRandomStoryPopup=lambda actor,file,pool,*_:events.append(pool)),
                   MMEReactionSounds=NS(PlayPresentationHighMoan=lambda *_:events.append('sound')),
                   MMEAlertsSkyrimNet=NS(NarrateArmorEquip=lambda *_:events.append('narrate')))
        args = 'target,equippedArmor,sourceLabel,allowRepeat,storyMode,initialLock,showPopup,milkController,armorClass'
        exec(translate('PresentClassified',args,SOURCE.replace(' + armorClass',' + str(armorClass)')),env)
        result = env['PresentClassified'](actor,'item',source,True,int(trap),locked,popup,None,1)
        self.assertEqual(result,not blocked and acquire)
        self.assertEqual(storage.values,{})
        self.assertEqual(storage.FormListCount(None,env['GetMovementActorListKey']()),0)
        return events

    def test_readied_automatic_equip_keeps_the_story_without_kneeling(self):
        self.assertEqual(self.present(),['first','sound','narrate','seen'])
        self.assertEqual(self.present(seen=True),['repeat','sound'])
        self.assertEqual(self.present(blocked='scene active'),[])
        self.assertEqual(self.present(acquire=False),[])

    def test_draw_during_automatic_pose_unlocks_without_reset(self):
        for draw in ('event','timer'):
            self.assertEqual(self.present(ready=False,draw=draw),
                             ['ZaZAPCHorFd','lock','first','sound','narrate','seen',10.,'unlock'])

    def test_protected_and_unreadied_poses_still_complete(self):
        for options in (dict(ready=False),dict(player=False),dict(locked=True),dict(source='Public API'),
                        dict(source='Vendor fitting',popup=False),dict(source='Automatic Trap Equip',trap=True),
                        dict(source='Automatic Trap Equip',trap=True,ready=False,draw='event')):
            pool = 'trap' if options.get('trap') else 'first'
            story = [pool] if options.get('popup',True) else []
            self.assertEqual(self.present(**options),['ZaZAPCHorFd','lock',*story,'sound','narrate','seen',
                                                     10.,'IdleForceDefaultState','unlock'],options)


class SavedArmorCalls(unittest.TestCase):
    def test_compiled_original_argument_counts(self):
        assembler = papyrus_assembler()
        with tempfile.TemporaryDirectory(prefix='MME-Armor-ABI-') as folder:
            shutil.copy2(ROOT / 'Scripts/MMEArmorIntroduction.pex', folder)
            subprocess.run([str(assembler), 'MMEArmorIntroduction', '-D', '-Q'], cwd=folder, check=True, capture_output=True)
            compiled = (Path(folder) / 'MMEArmorIntroduction.disassemble.pas').read_text(encoding='utf-8-sig')
        for name, count in [('TryAutomatic', 2), ('TryTrapIntroduction', 3), ('TryPresentation', 5), ('TryPresentationContext', 6)]:
            body = re.search(r'\.function\s+' + name + r'\s+static\b(.*?)\.endFunction', compiled, re.S | re.I).group(1)
            self.assertEqual(len(re.findall(r'(?m)^\s*\.param\s+', body)), count, name)

    def test_original_argument_counts(self):
        for name, count in [('TryAutomatic', 2), ('TryTrapIntroduction', 3), ('TryPresentation', 5), ('TryPresentationContext', 6)]:
            declaration = re.search(r'Bool Function ' + name + r'\(([^)]*)\)', SOURCE).group(1)
            self.assertEqual(len(declaration.split(',')), count, name)

    def test_legacy_automatic_never_grants_initial_lock(self):
        calls = []
        ns = {'Report': lambda *_: None, 'TryAutomaticEquipContext': lambda *a: calls.append(a) or True}
        exec(translate('TryAutomatic', 'target, equippedArmor', SOURCE), ns)
        self.assertTrue(ns['TryAutomatic']('actor', 'armor'))
        self.assertEqual(calls, [('actor', 'armor', False)])

    def test_legacy_trap_passes_through_guarded_legacy_presentation(self):
        calls = []
        ns = {'TryPresentation': lambda *a: calls.append(a) or False}
        exec(translate('TryTrapIntroduction', 'target, equippedArmor, sourceLabel', SOURCE), ns)
        self.assertFalse(ns['TryTrapIntroduction']('actor', 'armor', 'legacy'))
        self.assertEqual(calls, [('actor', 'armor', 'legacy', True, 1)])

    def test_legacy_presentation_keeps_lock_guard(self):
        calls = []
        ns = {'TryPresentationContext': lambda *a: calls.append(a) or False}
        exec(translate('TryPresentation', 'target, equippedArmor, sourceLabel, allowRepeat, storyMode', SOURCE), ns)
        self.assertFalse(ns['TryPresentation']('actor', 'armor', 'legacy', True, 2))
        self.assertEqual(calls, [('actor', 'armor', 'legacy', True, 2, False)])

    def test_controller_reuses_resolved_class(self):
        for path in [ROOT / 'Source/Scripts/MMEAlertsController.psc', ROOT / 'fomod/choices/ostim-only/Source/Scripts/MMEAlertsController.psc']:
            source = path.read_text()
            event = source.split('Event OnArmorEquipped(', 1)[1].split('EndEvent', 1)[0]
            self.assertEqual(1, event.count('MMEArmorScript.ClassifyArmor('))
            self.assertEqual(1, event.count('MMEArmorIntroduction.TryEquipStory('))
            self.assertIn('armorClass >= 1 && armorClass <= 4', event)
            self.assertIn('armorClass, initialLock, repeatTrap, repeatOrdinary', event)
            self.assertNotRegex(source, r'MMEArmorIntroduction\.TryAutomatic\(')
            self.assertNotRegex(source, r'MMEArmorIntroduction\.TryTrapIntroduction\(')

if __name__ == '__main__':
    unittest.main(testRunner=unittest.TextTestRunner(stream=sys.stdout))
