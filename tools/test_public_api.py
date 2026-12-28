"""Exercise the shipped roster code and check the menu inventory before packaging."""
from pathlib import Path
from types import SimpleNamespace as NS
import re
import unittest
from unittest.mock import Mock

from build_mcm_catalog import controls, generate, inventory, LINKED
from test_tentacle_tiers import Memory, translate

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "Source/Scripts"
STATE = (SCRIPTS / "MMEState.psc").read_text()
MENU = (SCRIPTS / "MMEAlertsMCM.psc").read_text()
CATALOG = (SCRIPTS / "MMEMenuCatalog.psc").read_text()


class Slots(list):
    def Find(self, actor):
        return self.index(actor) if actor in self else -1


def actor(problem=""):
    return NS(IsDeleted=lambda: problem == "deleted", IsDead=lambda: problem == "dead",
              IsDisabled=lambda: problem == "disabled", IsChild=lambda: problem == "ineligible")


class State(unittest.TestCase):
    def setUp(self):
        self.storage = Memory()
        self.controller = NS(MilkMaid=Slots([None]*20), MilkSlave=Slots([None]*100))
        self.env = dict(StorageUtil=self.storage, Milk=lambda: self.controller,
                        PapyrusUtil=NS(ActorArray=lambda n: Slots([None]*n),
                                      ResizeActorArray=lambda a, n: Slots(a[:n])),
                        MMEArmorScript=NS(IsMMEMilkMaid=lambda a, q: getattr(a, "marker", False)))
        for name, params in (("Unavailable", "target"), ("Members", "controller, slaves=False"),
                             ("Role", "target, controller"), ("CanRead", "target"),
                             ("Amount", "target"), ("Capacity", "target")):
            exec(translate(name, params, STATE), self.env)

    def test_empty_sparse_duplicate_and_moved_slots(self):
        q = self.controller
        members = self.env["Members"]
        self.assertEqual(members(q), [])
        a, b = actor(), actor()
        q.MilkMaid[0], q.MilkMaid[4], q.MilkMaid[-1] = a, a, b
        self.assertEqual(members(q), [a, b])
        copy = members(q)
        copy.clear()
        self.assertIs(q.MilkMaid[0], a)
        q.MilkMaid[0] = q.MilkMaid[4] = None
        q.MilkSlave[99] = a
        self.assertEqual(members(q), [b])
        self.assertEqual(members(q, True), [a])
        self.assertEqual(self.env["Role"](a, q), "slave")
        q.MilkMaid[2] = a
        self.assertEqual(self.env["Role"](a, q), "both")
        self.assertFalse(self.env["CanRead"](a))

    def test_unavailable_and_stale_markers(self):
        q = self.controller
        for state in ("dead", "deleted", "disabled", "ineligible"):
            a = actor(state)
            q.MilkMaid[0] = a
            self.assertEqual(self.env["Unavailable"](a), state)
            self.assertFalse(self.env["CanRead"](a))
            self.assertFalse(self.env["Members"](q))
        a = actor()
        a.marker = True
        self.assertEqual(self.env["Role"](a, q), "markers_only")
        self.assertFalse(self.env["CanRead"](a))
        self.assertFalse(self.env["CanRead"](None))
        self.assertEqual(self.env["Role"](a, None), "quest_missing")

    def test_missing_is_not_empty(self):
        self.assertEqual(self.env["Amount"](1), -1)
        self.assertEqual(self.env["Capacity"](1), -1)
        self.assertFalse(self.storage.values)
        self.storage.SetFloatValue(1, "MME.MilkMaid.MilkCount", 0)
        self.storage.SetFloatValue(1, "MME.MilkMaid.MilkMaximum", 4)
        self.assertEqual(self.env["Amount"](1), 0)
        self.assertEqual(self.env["Capacity"](1), 4)

    def test_silent_reads_and_array_guards(self):
        self.assertNotRegex(STATE, r"StorageUtil\.(Set|Unset)|MME_Storage\.|RegisterFor|Utility\.Wait|Debug\.")
        self.assertNotRegex(STATE + CATALOG, r"\b(?:MilkMaid|MilkSlave|slots|actors|row) [!=]= None")
        self.assertEqual(STATE.count("MasterDiagnostic("), 1)
        self.assertIn("If MMELog.IsDiagnosticEnabled()\n        MMELog.MasterDiagnostic", STATE)
        self.assertIn("MMEStateTests.Check()", (SCRIPTS / "MMERegressionTests.psc").read_text())


class Followers(unittest.TestCase):
    def setUp(self):
        class Alias:
            occupant = None
            refuse = False

            def GetActorRef(self):
                return self.occupant

            def Clear(self):
                self.occupant = None

            def ForceRefTo(self, who):
                if not self.refuse:
                    self.occupant = who

        self.roster = [Alias() for _ in range(20)]
        self.shields = [Alias() for _ in range(20)]
        self.alarms = []
        self.env = dict(Slots=self.roster, Shields=self.shields, ProtectionOff=False,
                        Writing=False, Ready=True, Revision=1,
                        Alarm=lambda who, reason: self.alarms.append(who))
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        for name, args in (("Protect", "i, who"), ("ApplyProtection", ""), ("SetEssential", "value")):
            code = translate(name, args, source).replace(' + i)', ' + str(i))')
            if name == "SetEssential":
                code = code.replace("value):", "value):\n    global Writing, ProtectionOff, Revision")
            exec(code, self.env)
        assignment = (SCRIPTS / "MMEActorAssignment.psc").read_text()
        exec(translate("ShowTiming", "requested, recorded", assignment), self.env)

    def public_api(self):
        env = self.env
        manager = (SCRIPTS / "MMEActorManager.psc").read_text()
        api = (SCRIPTS / "MMEExtensionsAPI.psc").read_text()
        env.update(PapyrusUtil=NS(ActorArray=lambda n: [None] * n, ResizeActorArray=lambda a, n: a[:n]),
                   StorageUtil=NS(GetIntValue=lambda *args: 1),
                   Controls=True, MMEState=NS(Milk=lambda: None),
                   MMEActorAssignment=NS(ValidateRole=lambda who, milk: "" if who else "invalid_actor"),
                   MMEExtensionsNative=NS(FollowerFacts=lambda who, joining: 1),
                   MMEFollowerCompatibility=NS(Owner=lambda who, flags: {1: "mme", 5: "nff", 65: "sever"}[flags]),
                   Workers=[None] * 20, WorkHold=[0] * 20, Owners=[""] * 20, Sandbox=[None] * 20, Gates=[NS(GetValueInt=lambda: 1)] * 20,
                   MMEWorkHandoff=NS(Active=lambda who, token, owner: {9: "sever", 10: "nff"}.get(token) == owner,
                                     Supported=lambda provider: provider in ("sever", "nff")),
                   MovementGate=NS(GetValueInt=lambda: 1), DistanceMode=1, Expected=list(range(20)),
                   CanInvite=lambda who: "no_sight")
        for fn, args in (("CanReadRoster", "rev"), ("Count", ""), ("Occupant", "i"),
                         ("FindSlot", "who,vacancy"), ("SlotOf", "who"),
                         ("FollowerSlot", "who"), ("FollowerCount", ""), ("Followers", ""), ("FollowerSlots", "rev"),
                         ("Waiting", "i"), ("Working", "i"), ("Assignment", "i"), ("MovementMode", "i, allow"),
                         ("OrderState", "who"), ("MovementOwner", "who"), ("MovementActive", "who"), ("InviteBlock", "who")):
            exec(translate(fn, args, manager), env)
        self.service = NS(**env)
        env["MMEActorManagerAPI"] = NS(Get=lambda: self.service)
        for fn in ("GetMilkMaidFollowers", "GetMilkMaidFollowerCount", "GetMilkLeakProvider",
                   "IsMilkMaidFollower", "GetFollowerAssignment", "GetFollowerMovementOwner", "IsFollowerMovementActive",
                   "GetFollowerOrderState", "GetFollowerBlockReason", "IsMilkLeaking"):
            args = "" if fn in ("GetMilkMaidFollowers", "GetMilkMaidFollowerCount", "GetMilkLeakProvider") else "target"
            exec(translate(fn, args, api.replace("MMEActorManager manager =", "manager =")), env)
        return NS(**env)

    def test_follower_index_preserves_slot_ids_and_rejects_stale_rows(self):
        api = self.public_api()
        first, last = object(), object()
        self.roster[3].occupant, self.roster[19].occupant = first, last
        rows = api.FollowerSlots(1)
        self.assertEqual((20, None, first, last), (len(rows), rows[0], rows[3], rows[19]))
        rows[3] = None
        self.assertIs(self.roster[3].occupant, first)
        self.roster[10].GetActorRef = lambda: self.env.update(Revision=2)
        self.assertEqual([], api.FollowerSlots(1))
        self.env["Writing"] = True
        self.assertEqual([], api.FollowerSlots(2))

    def test_order_slot_verifies_hints_and_finds_the_first_vacancy_in_one_pass(self):
        api = self.public_api()
        who = object()
        self.roster[1].occupant = object()
        self.roster[19].occupant = who
        for slot in self.roster:
            slot.GetActorRef = Mock(wraps=slot.GetActorRef)
        api.StorageUtil.GetIntValue = lambda *_: 19
        self.assertEqual(19, api.SlotOf(who))
        self.assertEqual(1, sum(slot.GetActorRef.call_count for slot in self.roster))
        for hint in (1, 0, -1, 20):
            api.StorageUtil.GetIntValue = lambda *_: hint
            self.assertEqual(19, api.FollowerSlot(who))
        self.assertEqual(2, api.SlotOf(None))
        for slot in self.roster:
            slot.GetActorRef.reset_mock()
        vacancy = [0]
        self.assertEqual(0, api.FindSlot(object(), vacancy))
        self.assertEqual([2], vacancy)
        self.assertEqual([0] + [1] * 19, [slot.GetActorRef.call_count for slot in self.roster])

    def test_invitations_still_reject_duplicates_full_rosters_and_external_owners(self):
        self.public_api()
        env = self.env
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        source = source.replace("Keyword npc =", "Actor npc =").replace(" as Keyword", "")
        env.update(Controls=True, MMEAlertsController=NS(IsExtensionsEnabled=lambda: True),
                   MMEState=NS(Milk=lambda: None), MMEActorAssignment=NS(ValidateRole=lambda *_: ""),
                   Game=NS(GetFormFromFile=lambda *_: object()), OrderFacts=lambda *_: 1, DutyBlock=lambda *_: "",
                   MMEFollowerCompatibility=NS(Owner=lambda *_: "mme", PauseReason=lambda *_: ""),
                   MMEArmorScript=NS(HasDeviousHeavyBondage=lambda who: False))
        exec(translate("CheckInvitation", "who,dialogue,member,vacancy,work=False", source), env)
        exec(translate("CanInvite", "who,dialogue=False", source), env)
        invite = env["CanInvite"]
        who = NS(Is3DLoaded=lambda: True, HasKeyword=lambda _: True)
        self.roster[19].occupant = who
        self.assertEqual("already_following", invite(who))
        for slot in self.roster[1:]:
            slot.occupant = object()
        self.assertEqual("full", invite(who))
        self.roster[19].occupant = None
        self.assertEqual("", invite(who))
        env["MMEFollowerCompatibility"].Owner = lambda *_: "nff"
        self.assertEqual("external", invite(who))
        self.assertEqual("", env["CheckInvitation"](who, False, 0, 19, True))
        env["MMEFollowerCompatibility"].Owner = lambda *_: "teammate"
        self.assertEqual("external", env["CheckInvitation"](who, False, 0, 19, True))

    def test_stale_vacancy_never_displaces_another_maid(self):
        api = self.public_api()
        who, other = object(), object()
        vacancy = [0]
        self.assertEqual(0, api.FindSlot(who, vacancy))
        self.roster[vacancy[0]].occupant = other
        self.env.update(OrderFacts=lambda *_: 1, DutyBlock=lambda *_: "")
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        exec(translate("ClaimSlot", "who,rev,dialogue,i,work=False", source), self.env)
        for slot in (vacancy[0], -1, len(self.roster)):
            self.assertEqual("stale", self.env["ClaimSlot"](who, 1, False, slot))
        self.assertIs(other, self.roster[vacancy[0]].occupant)

    def test_first_duty_claims_once_and_only_announces_success(self):
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        code = translate("AssignOrder", "who, stay, work, rev, clicked, rosterOrder", source)
        code = code.replace("rosterOrder):", "rosterOrder):\n    global Writing, DialogueActor")
        self.roster[1].occupant = object()
        for outcome in ("working", "waiting", "stale", "unavailable"):
            for dialogue in (True, False):
                with self.subTest(outcome=outcome, dialogue=dialogue):
                    who = Mock()
                    calls = Mock()
                    calls.storage.GetIntValue.return_value = 0
                    env = dict(Ready=True, Writing=False, Revision=1, DialogueActor=None, Controls=True,
                               Utility=NS(GetCurrentRealTime=lambda: 1), ResetTiming=calls.reset,
                               Slots=self.roster, CheckInvitation=Mock(return_value=""),
                               ClaimSlot=Mock(return_value=""), ApplyDuty=Mock(return_value=outcome),
                               StorageUtil=calls.storage, ReleaseSlot=calls.release, PublishOrder=calls.publish,
                               Owners=["", "", "mme"], Assignment=lambda i: outcome, QueueTick=calls.wake,
                               MMESkyrimNetVoiceControls=calls.poses, MMEOrderFeedback=calls.feedback)
                    exec(translate("FindSlot", "who,vacancy", source), env)
                    exec(code, env)
                    work = outcome == "working"
                    clicked = 0 if dialogue else -1
                    self.assertEqual(env["AssignOrder"](who, True, work, 1, clicked, not dialogue), outcome)
                    calls.poses.YieldFullnessPose.assert_called_once_with(who)
                    pending = dialogue and outcome in ("working", "waiting")
                    self.assertIs(env["DialogueActor"], who if pending else None)
                    self.assertFalse(env["Writing"])
                    env["CheckInvitation"].assert_called_once_with(who, False, 0, 2, work)
                    env["ClaimSlot"].assert_called_once_with(who, 1, False, 2, work)
                    env["ApplyDuty"].assert_called_once_with(2, who, True, 1, dialogue, work, True, True)
                    if outcome in ("working", "waiting"):
                        calls.storage.SetIntValue.assert_called_once_with(who, "MMEExt.FollowSlot", 2)
                        calls.publish.assert_called_once_with(2, who, "mme")
                        calls.feedback.Report.assert_called_once_with(who, outcome)
                        who.SendModEvent.assert_any_call("MMEExtensions_FollowerJoined", "mme", 2)
                        calls.release.assert_not_called()
                    else:
                        calls.release.assert_called_once_with(2, who, "rollback")
                        calls.publish.assert_not_called()
                        calls.feedback.Report.assert_not_called()
                        who.SendModEvent.assert_not_called()

    def test_wait_is_independent_of_pause_and_follow_distance(self):
        api = self.public_api()
        a = actor()
        a.Is3DLoaded = lambda: True
        self.roster[2].occupant = a
        api.Owners[2] = "mme"
        self.assertEqual(api.GetFollowerAssignment(a), "follow")
        self.assertEqual(api.MovementMode(2, True), 1)
        api.Sandbox[2] = api.Expected[2] = 900
        api.Gates[2] = NS(GetValueInt=lambda: 2)
        a.GetCurrentPackage = lambda: 900
        self.assertEqual(api.GetFollowerAssignment(a), "wait")
        self.assertFalse(api.IsFollowerMovementActive(a))
        self.assertEqual(api.MovementMode(2, True), 2)
        self.assertEqual(api.MovementMode(2, False), 0)
        api.Workers[2] = a
        self.assertEqual(api.GetFollowerAssignment(a), "work")
        self.assertEqual(api.MovementMode(2, True), 3)
        self.assertEqual(api.MovementMode(2, False), 0)
        api.Workers[2] = None
        api.Owners[2] = "sever"
        self.assertEqual(api.GetFollowerAssignment(a), "wait")
        self.roster[2].occupant = None
        self.assertEqual(api.GetFollowerAssignment(a), "none")

    def test_order_state_waits_for_both_sides_of_an_ownership_handoff(self):
        api = self.public_api()
        who = object()
        self.roster[2].occupant = who
        api.Owners[2] = "mme"
        self.service.OrderState = Mock(wraps=self.service.OrderState)
        self.assertEqual("follow", api.GetFollowerOrderState(who))
        self.service.OrderState.assert_called_once_with(who)
        api.Sandbox[2] = api.Expected[2]
        self.assertEqual("wait", api.GetFollowerOrderState(who))
        api.Workers[2] = who
        self.assertEqual("work", api.GetFollowerOrderState(who))
        for provider, flags in (("nff", 5), ("sever", 65)):
            with self.subTest(provider=provider):
                api.MMEExtensionsNative.FollowerFacts = lambda *_: flags
                self.assertEqual("external", api.GetFollowerOrderState(who))
                api.Owners[2] = provider
                self.assertEqual("external", api.GetFollowerOrderState(who))
                api.WorkHold[2] = 9 if provider == "sever" else 10
                self.assertEqual("work", api.GetFollowerOrderState(who))
                api.MMEExtensionsNative.FollowerFacts = lambda *_: 1
                self.assertEqual("external", api.GetFollowerOrderState(who))
                api.WorkHold[2] = 0
                api.Owners[2] = "mme"
                self.assertEqual("work", api.GetFollowerOrderState(who))

    def test_order_state_hides_invalid_reads_and_checks_unassigned_actors(self):
        api = self.public_api()
        who = object()
        self.assertEqual("none", api.GetFollowerOrderState(who))
        api.MMEExtensionsNative.FollowerFacts = lambda *_: 5
        self.assertEqual("external", api.GetFollowerOrderState(who))
        self.assertEqual("", api.GetFollowerOrderState(None))
        self.roster[1].occupant = who
        api.Owners[1] = "mme"
        self.env["Writing"] = True
        self.assertEqual("", api.GetFollowerOrderState(who))
        self.env["Writing"] = False
        self.env["SlotOf"] = lambda actor: -1
        self.assertEqual("", api.GetFollowerOrderState(who))
        self.env["SlotOf"] = api.SlotOf

        def changed(*_):
            self.env["Revision"] += 1
            return 1

        api.MMEExtensionsNative.FollowerFacts = changed
        self.assertEqual("", api.GetFollowerOrderState(who))
        api.MMEExtensionsNative.FollowerFacts = lambda *_: 1
        self.service.Controls = False
        self.assertEqual("", api.GetFollowerOrderState(who))
        self.service = None
        self.assertEqual("", api.GetFollowerOrderState(who))

    def test_public_snapshot_and_movement(self):
        api = self.public_api()
        a = NS(Is3DLoaded=lambda: True, GetCurrentPackage=lambda: 19)
        b = object()
        self.roster[0].occupant = object()
        self.roster[2].occupant = b
        self.roster[19].occupant = a
        api.Owners[19] = "mme"
        self.assertEqual(api.GetMilkMaidFollowerCount(), 2)
        snapshot = api.GetMilkMaidFollowers()
        self.assertEqual(snapshot, [b, a])
        snapshot.clear()
        self.assertTrue(api.IsMilkMaidFollower(a))
        self.assertFalse(api.IsMilkMaidFollower(None))
        self.assertTrue(api.IsFollowerMovementActive(a))
        self.assertEqual(api.GetFollowerMovementOwner(a), "mme")
        api.Gates[19] = NS(GetValueInt=lambda: 0)
        self.assertFalse(api.IsFollowerMovementActive(a))
        api.Gates[19] = api.Gates[1]
        a.GetCurrentPackage = lambda: 999
        self.assertFalse(api.IsFollowerMovementActive(a))
        for owner in ("nff", "sever", "vanilla", "teammate", "nff_reserved"):
            api.Owners[19] = owner
            self.assertEqual(api.GetFollowerMovementOwner(a), owner)
            self.assertTrue(api.IsMilkMaidFollower(a))
            self.assertFalse(api.IsFollowerMovementActive(a))
        self.assertEqual(api.GetFollowerMovementOwner(object()), "none")
        self.assertEqual(api.GetFollowerBlockReason(object()), "no_sight")
        self.assertEqual(api.GetFollowerBlockReason(None), "invalid_actor")

    def test_unavailable_and_changing_roster(self):
        api = self.public_api()
        self.roster[1].occupant = actor()
        self.roster[5].GetActorRef = lambda: self.env.update(Revision=self.env["Revision"] + 1)
        self.assertEqual(api.GetMilkMaidFollowers(), [])
        self.assertEqual(api.GetMilkMaidFollowerCount(), -1)
        self.env["Writing"] = True
        self.assertEqual(api.GetFollowerBlockReason(actor()), "busy")
        self.service = None
        self.assertEqual(api.GetMilkMaidFollowers(), [])
        self.assertEqual(api.GetMilkMaidFollowerCount(), -1)
        self.assertFalse(api.IsMilkMaidFollower(actor()))
        self.assertEqual(api.GetFollowerMovementOwner(actor()), "unavailable")
        self.assertEqual(api.GetFollowerBlockReason(actor()), "unavailable")

    def test_leaks_require_an_observed_effect(self):
        api = self.public_api()
        target = NS(Is3DLoaded=lambda: True)
        sources = ("GetLeakSource", "OninusActive", "OriginalActive", "DWActive")
        impl = (SCRIPTS / "MMEMilkLeakAPI.psc").read_text()
        for name in (*sources, "pending", "fx", "dry", "unsupported"):
            checks = {key: (lambda who, k=key: k == name) for key in sources}
            checks["MMEExtensionsNative"] = NS(MilkFXState=lambda who: {"fx":1, "pending":2, "unsupported":-1}.get(name,0))
            exec(translate("IsLeaking", "target", impl), checks)
            self.env["MMEMilkLeakAPI"] = NS(IsLeaking=checks["IsLeaking"], ProviderName=lambda: "Milk FX")
            self.assertEqual(api.GetMilkLeakProvider(), "Milk FX")
            self.assertEqual(api.IsMilkLeaking(target), name in (*sources, "fx"))
        self.assertFalse(api.IsMilkLeaking(None))
        self.assertFalse(api.IsMilkLeaking(NS(Is3DLoaded=lambda: False)))

    def test_follower_events_require_a_committed_change(self):
        api = self.public_api()
        env = self.env
        events = []
        npc = NS(GetFormID=lambda: 42, IsDeleted=lambda: False)
        def receive(name, value, slot):
            self.assertFalse(env["Writing"])
            events.append((name, value, slot))
        npc.SendModEvent = receive
        env.update(MMESkyrimNetVoiceControls=Mock(), MMEOrderFeedback=NS(Report=lambda *args:None), MMEExtensionsNative=NS(ReleaseFollowerOutfit=lambda actor: None),
                   ShutdownPending=False, Controls=True, Utility=NS(GetCurrentRealTime=lambda: 1.0),
                   ResetTiming=lambda: None, QueueTick=lambda: None, CheckInvitation=lambda *args: "",
                   Bind=lambda *args: "stale", ReleaseSlot=lambda *args: "release_failed")
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        for fn, args in (("NotifyDismissed", "who,reason,slot"), ("RecordOwner", "i,who,owner,rev"),
                         ("Order", "who,dismiss,rev,dialogue=False,clicked=-1"),
                         ("DismissAll", "rev")):
            code = translate(fn, args, source.replace("new Actor[20]", "PapyrusUtil.ActorArray(20)"))
            if fn in ("Order", "DismissAll"):
                code = code.replace("\n", "\n    global Writing, ShutdownPending\n", 1)
            exec(code, env)
        order = env["Order"]
        self.assertEqual(order(npc, False, 1), "stale")
        self.assertEqual(order(npc, True, 1), "release_failed")
        self.assertEqual(events, [])
        api.Owners[1] = "mme"
        env["Bind"] = lambda *args: "following"
        self.assertEqual(order(npc, False, 1), "following")
        self.assertEqual(events.pop(), ("MMEExtensions_FollowerJoined", "mme", 1))
        self.roster[1].occupant = npc
        api.Owners[1] = ""
        for owner in ("mme", "mme", "sever", "sever"):
            env["RecordOwner"](1, npc, owner, 1)
        env["RecordOwner"](1, npc, "nff", 99)
        self.assertEqual(events, [("MMEExtensions_FollowerOwnerChanged", "sever", 1)])
        events.clear()
        env["ReleaseSlot"] = lambda *args: "dismissed"
        self.assertEqual(order(npc, True, 1), "dismissed")
        self.assertEqual(events.pop(), ("MMEExtensions_FollowerDismissed", "order", 1))
        self.roster[2].occupant = object()
        env["ReleaseSlot"] = lambda i, *_: "dismissed" if i == 1 else "release_failed"
        self.assertEqual(env["DismissAll"](1), "release_failed")
        self.assertEqual(events, [("MMEExtensions_FollowerDismissed", "dismiss_all", 1)])

    def test_ten_slots_toggle_dismiss_and_reuse(self):
        actors = [object() for _ in range(20)]
        for i, actor in enumerate(actors):
            self.roster[i].occupant = actor
        for enabled in (True, False, True):
            self.assertTrue(self.env["SetEssential"](enabled))
            self.assertIsNone(self.shields[0].occupant)
            for i in range(1, 20):
                self.assertIs(self.shields[i].occupant, actors[i] if enabled else None)
                self.assertIs(self.roster[i].occupant, actors[i])
        self.assertTrue(self.env["Protect"](19, None))
        self.assertIsNone(self.shields[19].occupant)
        replacement = object()
        self.assertTrue(self.env["Protect"](19, replacement))
        self.assertIs(self.shields[19].occupant, replacement)
        self.assertEqual(self.alarms, [])

    def test_failure_rolls_back_and_releases_write_lock(self):
        self.roster[1].occupant = object()
        self.roster[19].occupant = object()
        self.shields[19].refuse = True
        self.assertTrue(self.env["SetEssential"](False))
        self.assertFalse(self.env["SetEssential"](True))
        self.assertTrue(self.env["ProtectionOff"])
        self.assertFalse(self.env["Writing"])
        self.assertTrue(all(a.occupant is None for a in self.shields))
        self.assertEqual(self.alarms, [self.roster[19].occupant])

    def test_empty_slots_and_competing_changes(self):
        self.shields[3].occupant = object()
        self.assertTrue(self.env["ApplyProtection"]())
        self.assertIsNone(self.shields[3].occupant)
        self.env["Writing"] = True
        self.assertFalse(self.env["SetEssential"](False))
        self.assertFalse(self.env["ProtectionOff"])
        self.assertEqual(self.env["Revision"], 1)

    def test_order_timing_scope(self):
        show = self.env["ShowTiming"]
        self.assertTrue(show(0, 42))
        self.assertTrue(show(42, 42))
        self.assertFalse(show(42, 17))
        self.assertFalse(show(42, 0))

    def movement_tick(self):
        env = self.env
        actor = NS(Is3DLoaded=lambda: True, GetCurrentPackage=lambda: "follow",
                   GetPositionX=lambda: 0, GetPositionY=lambda: 0, GetDistance=lambda _: 300)
        self.roster[1].occupant = actor
        env.update(ShutdownPending=False, DialogueActor=None, TimedActor=actor, TimedSlot=1,
                   RosterPending=False, Refreshing=False, StartX=0, StartY=0, Expected=[None, "follow"],
                   Workers=[None] * 20, Issued=100, IssuedActive=20, PackageAt=-1, FirstMotion=-1,
                   CheckSoon=False, RetrySlot=[False] * 20, SweptRevision=0, HasAssignments=False, NextSweep=0,
                   MMEAlertsController=NS(IsExtensionsEnabled=lambda: True), MMEState=NS(Milk=lambda: None),
                   MMEExtensionsNative=NS(GetMovementSlapSession=lambda: 1),
                   MMELog=NS(ActiveTime=lambda: 20.25, Elapsed=lambda *_: 0.1),
                   StorageUtil=NS(GetIntValue=lambda *_: 1), Game=NS(GetPlayer=lambda: None),
                   Utility=NS(GetCurrentRealTime=lambda: 130), RegisterForSingleUpdate=Mock(),
                   Reconcile=Mock(return_value=False))
        source = (SCRIPTS / "MMEActorManager.psc").read_text()
        source = re.sub(r"(?m)^( +)Trace\(.*\)$", r"\1pass", source)
        source = source.replace("Event CombatChanged(", "Function CombatChanged(").replace("EndEvent", "EndFunction")
        source = source.replace("Package observed", "Actor observed").replace("Session as String", "str(Session)")
        source = source.replace("new Bool[20]", "[False] * 20")
        for name, args in (("QueueTick", ""), ("CombatChanged", "eventName, detail, value, sender"),
                           ("Wake", ""), ("ObservePackage", "who, observed"), ("Sample", ""), ("Tick", "")):
            code = translate(name, args, source)
            fields = "RosterPending, TimedActor, PackageAt, FirstMotion, DialogueActor, WorkScanning, RetryWork"
            fields += ", CheckSoon, RetrySlot, SweptRevision, HasAssignments, NextSweep"
            exec(code.replace("):\n", "):\n    global " + fields + "\n", 1), env)
        return env

    def test_hud_save_preserves_pending_check_and_consumes_it_once(self):
        manager = (SCRIPTS / "MMEActorManager.psc").read_text()
        self.assertRegex(manager, r"(?m)^Bool CheckSoon$")
        env = self.movement_tick()
        env.update(CheckSoon=True, SweptRevision=1, NextSweep=30.25, TimedActor=None)
        env["Tick"]()
        env["Reconcile"].assert_called_once_with(1, self.roster[1].occupant, None)
        self.assertFalse(env["CheckSoon"])
        env["Tick"]()
        env["Reconcile"].assert_called_once()
        env["RegisterForSingleUpdate"].assert_called_with(10.0)

    def test_one_paused_follower_does_not_recheck_the_rest_every_second(self):
        env = self.movement_tick()
        env["TimedActor"] = None
        self.roster[19].occupant = object()
        env["Reconcile"].side_effect = lambda i, *_: i == 19
        env["Tick"]()
        env["RegisterForSingleUpdate"].assert_called_with(1.0)
        env["MMELog"].ActiveTime = lambda: 21.25
        env["Reconcile"].side_effect = None
        env["Tick"]()
        self.assertEqual([1, 19, 19], [args[0] for args, _ in env["Reconcile"].call_args_list])
        env["RegisterForSingleUpdate"].assert_called_with(9.0)
        env["MMELog"].ActiveTime = lambda: 30.25
        env["Tick"]()
        self.assertEqual([1, 19, 19, 1, 19], [args[0] for args, _ in env["Reconcile"].call_args_list])

    def test_load_before_recovery_and_combat_wake_during_retry(self):
        env = self.movement_tick()
        env["RetrySlot"] = env["TimedActor"] = None
        self.roster[19].occupant = object()
        def needs_cover(i, *_):
            env["RetrySlot"][i] = i == 19
            return False
        env["Reconcile"].side_effect = needs_cover
        env["Tick"]()
        env["RegisterForSingleUpdate"].assert_called_with(1.0)
        env["Tick"]()
        env["CombatChanged"]("", "", 0, None)
        env["Tick"]()
        self.assertEqual([1, 19, 19, 1, 19], [args[0] for args, _ in env["Reconcile"].call_args_list])

    def test_empty_roster_ignores_combat_until_an_order_changes_it(self):
        env = self.movement_tick()
        env["TimedActor"] = self.roster[1].occupant = None
        env["Tick"]()
        env["CombatChanged"]("", "", 0, None)
        env["RegisterForSingleUpdate"].assert_not_called()
        self.roster[12].occupant = object()
        env["Revision"] += 1
        env["CombatChanged"]("", "", 0, None)
        env["RegisterForSingleUpdate"].assert_called_once_with(0.12)
        env["Tick"]()
        env["Reconcile"].assert_called_once_with(12, self.roster[12].occupant, None)

    def test_worker_scan_skips_empty_wave_before_quest_or_backend_checks(self):
        env = self.env
        service = NS(WorkPending=Mock(return_value=False), RequestWorkPatron=Mock(return_value=1))
        natives = NS(LoadedPatronWorkers=Mock(return_value=[]), WorkersNearPatrons=Mock(return_value=[]))
        env.update(WorkDue=lambda: True, Workers=[1, 2], WorkWave=0, Session=7, WorkSettings="settings",
                   Utility=NS(IsInMenuMode=lambda: False, GetCurrentRealTime=lambda: 10),
                   MMEState=NS(Milk=lambda: NS(MilkMaidFaction="maid")),
                   JsonUtil=NS(GetIntValue=lambda *args: 2),
                   MMEPatronService=NS(AllowMaidCustomers=lambda: False),
                   MMEExtensionsNative=natives, MMEPatronEncounterAPI=service)
        manager = (SCRIPTS / "MMEActorManager.psc").read_text()
        code = translate("RunWork", "epoch", manager.replace("Faction excludedMaids", "Actor excludedMaids = None"))
        exec(code.replace("epoch):", "epoch):\n    global WorkWave"), env)
        env["RunWork"](7)
        natives.WorkersNearPatrons.assert_not_called()
        natives.LoadedPatronWorkers.return_value = [1, 2]
        env["RunWork"](7)
        natives.WorkersNearPatrons.assert_called_once_with([1, 2], "maid")
        service.WorkPending.assert_not_called()
        self.assertEqual(0, env["WorkWave"])
        natives.WorkersNearPatrons.return_value = [2]
        env["MMEPatronService"].AllowMaidCustomers = lambda: True
        env["RunWork"](7)
        natives.WorkersNearPatrons.assert_called_with([1, 2], None)
        service.RequestWorkPatron.assert_called_once_with(2, 7)
        self.assertEqual(1, env["WorkWave"])

    def test_pause_does_not_timeout_movement_or_force_a_sweep(self):
        env = self.movement_tick()
        env["Tick"]()
        self.assertEqual(0.25, env["PackageAt"])
        env["Reconcile"].assert_not_called()
        env["RegisterForSingleUpdate"].assert_called_once_with(0.12)
        env["TimedActor"].GetPositionX = lambda: 12
        env["MMELog"].ActiveTime = lambda: 20.5
        env["Tick"]()
        self.assertEqual(0.5, env["FirstMotion"])
        self.assertIsNone(env["TimedActor"])
        env["RegisterForSingleUpdate"].assert_called_with(10.0)

    def test_combat_interrupts_sampling_and_coalesces_repeated_events(self):
        env = self.movement_tick()
        for _ in range(3):
            env["CombatChanged"]("", "", 0, None)
        env["RegisterForSingleUpdate"].assert_called_once_with(0.12)
        env["Tick"]()
        env["Reconcile"].assert_called_once_with(1, env["TimedActor"], None)
        self.assertFalse(env["RosterPending"])
        env["Tick"]()
        env["Reconcile"].assert_called_once()

    def test_alias_wake_during_a_sweep_queues_one_more_check(self):
        env = self.movement_tick()

        def changed(*_):
            env["Wake"]()
            env["Reconcile"].side_effect = None
            return False

        env["Reconcile"].side_effect = changed
        env["Wake"]()
        env["Tick"]()
        self.assertTrue(env["RosterPending"])
        env["Tick"]()
        self.assertFalse(env["RosterPending"])
        env["Tick"]()
        self.assertEqual(2, env["Reconcile"].call_count)

    def test_three_active_seconds_still_end_sampling(self):
        env = self.movement_tick()
        env["MMELog"].ActiveTime = lambda: 23.0
        env["Tick"]()
        self.assertIsNone(env["TimedActor"])
        self.assertEqual(-1, env["FirstMotion"])
        env["RegisterForSingleUpdate"].assert_called_once_with(10.0)

    def test_handoff_detected_during_sample_runs_the_roster_now(self):
        env = self.movement_tick()
        env["TimedActor"].GetCurrentPackage = lambda: "other"
        env["MMEExtensionsNative"].FollowerFacts = lambda *_: 0
        gate = Mock()
        env.update(Owners=[None, "mme"], Gates=[None, gate],
                   MMEFollowerCompatibility=NS(Owner=lambda *_: "external"))
        env["Tick"]()
        gate.SetValue.assert_called_once_with(0)
        env["Reconcile"].assert_called_once_with(1, env["TimedActor"], None)


class WorkHandoff(unittest.TestCase):
    def setUp(self):
        self.maid = Mock()
        self.maid.IsDeleted.return_value = False
        self.maid.Is3DLoaded.return_value = True
        self.maid.GetAV.return_value = 0
        self.maid.SetAV.side_effect = lambda _, value: setattr(self.maid.GetAV, "return_value", value)
        self.seat = Mock(isWaiting=False, waitTime=0)
        self.seat.GetID.return_value = 11
        self.env = dict(Math=NS(LogicalAnd=lambda a, b: a & b), Game=NS(GetModByName=lambda _: 0),
                        StorageUtil=Memory(), Utility=Mock(), MMEExtensionsNative=Mock(), ActorUtil=Mock(),
                        MMELog=Mock(), MMEWorkSever=Mock(), MMEFollowerCompatibility=Mock(),
                        NetherSlot=Mock(return_value=self.seat))
        self.env["MMEFollowerCompatibility"].Owner.return_value = "nff"
        source = (SCRIPTS / "MMEWorkHandoff.psc").read_text().replace("FollowerAliasScript member", "Actor member")
        source = source.replace('actor=" + who)', 'actor=" + str(who))')
        for name, args in [("Matches", "token,owner"), ("Active", "who,token,owner"), ("Check", "who,token,owner"),
                           ("Begin", "who,owner,temporary"), ("Finish", "who,token,localWork")]:
            exec(translate(name, args, source), self.env)

    def test_nff_rearmed_unload_timer_does_not_replace_the_original_deadline(self):
        self.maid.GetAV.return_value = 1
        self.seat.isWaiting, self.seat.waitTime = True, 12.5
        self.env["Utility"].GetCurrentGameTime.return_value = 10
        token = self.env["Begin"](self.maid, "nff", True)
        self.assertEqual(token, 382)
        self.assertFalse(self.seat.isWaiting)
        self.maid.Is3DLoaded.return_value = False
        self.seat.isWaiting, self.seat.waitTime = True, 14
        self.assertTrue(self.env["Check"](self.maid, token, "nff"))
        self.assertFalse(self.seat.isWaiting)
        self.env["Utility"].GetCurrentGameTime.return_value = 50
        self.env["Finish"](self.maid, token, "point")
        self.assertEqual(self.seat.waitTime, 52.5)
        self.assertTrue(self.seat.isWaiting)
        self.maid.SetAV.assert_not_called()
        self.assertEqual({}, self.env["StorageUtil"].values)

    def test_nff_follow_resumes_unless_the_seat_changed(self):
        for seat in (self.seat, None):
            self.env["NetherSlot"].return_value = self.seat
            token = self.env["Begin"](self.maid, "nff", False)
            self.assertEqual(self.maid.GetAV.return_value, 1)
            self.env["NetherSlot"].return_value = seat
            self.env["Finish"](self.maid, token, "point")
            self.assertEqual(self.maid.GetAV.return_value, 0 if seat else 1)

    def test_sever_preserves_wait_and_yields_to_another_owner(self):
        self.maid.GetAV.return_value = 1
        self.env["MMEFollowerCompatibility"].Owner.return_value = "sever"
        token = self.env["Begin"](self.maid, "sever", True)
        self.env["Finish"](self.maid, token, "point")
        self.env["MMEFollowerCompatibility"].Owner.return_value = "nff"
        self.env["Finish"](self.maid, token, "point")
        self.env["MMEWorkSever"].ReturnFollower.assert_called_once_with(self.maid, True)
        self.maid.SetAV.assert_not_called()

    def test_sever_parks_without_adding_a_competing_leisure_package(self):
        controller = Mock()
        self.env["Game"].GetFormFromFile = lambda *_: controller
        source = (SCRIPTS / "MMEWorkSever.psc").read_text()
        source = source.replace("SeverActions_Follow controller", "Actor controller").replace(" as SeverActions_Follow", "")
        for name, args in (("Hold", "who,alreadyWaiting"), ("ReturnFollower", "who,wasWaiting")):
            exec(translate(name, args, source), self.env)
        self.assertTrue(self.env["Hold"](self.maid, False))
        controller.SetSandboxFlag.assert_called_once_with(self.maid, True)
        controller.SetActivelyFollowing.assert_called_once_with(self.maid, False)
        controller.YieldSafeInteriorToWait.assert_called_once_with(self.maid, None)
        controller.SandboxHeld.assert_not_called()
        self.env["ReturnFollower"](self.maid, False)
        controller.StopSandbox.assert_called_once_with(self.maid)
        self.assertTrue(self.env["Hold"](self.maid, True))
        controller.RemoveWaitSandboxPackages.assert_called_once_with(self.maid)
        self.env["ReturnFollower"](self.maid, True)
        controller.SandboxHeld.assert_called_once_with(self.maid, -1, False)

    def test_sever_reset_is_bounded_and_only_for_its_wait(self):
        source = (SCRIPTS / "MMEWorkSever.psc").read_text().replace("Package observed =", "Actor observed =")
        source = re.sub(r'MMELog\.MasterDiagnostic\(.*\)', 'Trace()', source)
        self.env["IsWaitPackage"] = lambda package: package == "sever-wait"
        exec(translate("StartLocal", "who,work", source), self.env)
        util = self.env["ActorUtil"]
        self.maid.GetAV.return_value = 1
        self.maid.IsInCombat.return_value = False
        self.maid.GetCurrentScene.return_value = None
        self.maid.GetCurrentPackage.return_value = "other"
        self.env["StartLocal"](self.maid, "work")
        util.RemovePackageOverride.assert_not_called()
        self.maid.GetCurrentPackage.return_value = "sever-wait"
        util.RemovePackageOverride.return_value = True
        self.env["StartLocal"](self.maid, "work")
        self.assertEqual([call.args[1] for call in util.RemovePackageOverride.call_args_list],
                         ["sever-wait"] * 5 + ["work"])
        util.AddPackageOverride.assert_called_once_with(self.maid, "work", 100, 1)


class FieldOrders(unittest.TestCase):
    def test_bottle_collection_skips_invalid_slots_and_busy_maids(self):
        class Roster(list):
            def Find(self, who, start=0):
                return self.index(who, start) if who in self[start:] else -1

        source = (SCRIPTS / "MMEMilkCollection.psc").read_text()
        env = dict(MMEAnimationSafety=NS(GetOwner=lambda who: ""),
                   StorageUtil=NS(GetIntValue=lambda *args: 0))
        exec(translate("Eligible", "who, playerRef, roster, excluded, slot", source), env)
        eligible = env["Eligible"]
        maid, player = object(), object()
        roster = Roster([player] + [None] * 18 + [maid])
        excluded = Roster([None])
        self.assertTrue(eligible(maid, player, roster, excluded, 19))
        self.assertFalse(eligible(player, player, roster, excluded, 0))
        self.assertFalse(eligible(maid, player, roster, excluded, 18))
        self.assertFalse(eligible(maid, player, roster, Roster([maid]), 19))
        roster[1] = maid
        for i in (1, 19):
            self.assertFalse(eligible(maid, player, roster, excluded, i))
        roster[1] = None
        env["MMEAnimationSafety"].GetOwner = lambda who: "busy"
        self.assertFalse(eligible(maid, player, roster, excluded, 19))
        env["MMEAnimationSafety"].GetOwner = lambda who: ""
        env["StorageUtil"].GetIntValue = lambda *args: 1
        self.assertFalse(eligible(maid, player, roster, excluded, 19))

    def test_dashboard_range_preserves_other_blocks(self):
        env = dict(MMEExtensionsNative=NS(FollowerFacts=lambda who, joining: who.facts,
                                           RosterFacts=lambda who: who.area),
                   Math=NS(LogicalAnd=int.__and__, LogicalNot=int.__invert__))
        exec(translate("OrderFacts", "who,rosterOrder", (SCRIPTS / "MMEActorManager.psc").read_text()), env)
        for bits in [1, 1|16, 1|64, 1|256, 1|1024]:
            for distance in [0, 128]:
                maid = NS(facts=bits|32|distance, area=1)
                self.assertEqual(env["OrderFacts"](maid, True), bits)
                self.assertEqual(env["OrderFacts"](maid, False), maid.facts)
                for area in [0, 17]:
                    maid.area = area
                    self.assertEqual(env["OrderFacts"](maid, True), bits|32)

    def test_spoken_share_cannot_exceed_carried_or_earned(self):
        env = dict(StorageUtil=NS(GetIntValue=lambda who, key, default: who.earned),
                   Game=NS(GetForm=lambda form: form))
        exec(translate("Earnings", "who", (SCRIPTS / "MMEFieldOrders.psc").read_text()), env)
        orders = []
        manager = NS(SpeakOrder=lambda *args: orders.append(args))
        env.update(MMEOrderFeedback=NS(Receipt=lambda *args:None), MMEFieldOrders=NS(Earnings=env["Earnings"]), MMEActorManagerAPI=NS(Get=lambda: manager))
        controller = (SCRIPTS / "MMEAlertsController.psc").read_text()
        exec(translate("MMEShare", "maid", controller), env)
        for earned, carried, available in [(3, 70, 3), (70, 3, 3), (3, 0, 0), (0, 70, 0), (-1, 70, 0)]:
            maid = NS(earned=earned, GetItemCount=lambda coin: carried)
            self.assertEqual(env["Earnings"](maid), available)
            orders.clear()
            env["MMEShare"](maid)
            self.assertEqual(orders, [(maid, "share", available)] if available else [])

    def test_speaker_only_duty_actions(self):
        script = (SCRIPTS / "MMEAlertsController.psc").read_text()
        for name in ("Follow", "Wait", "Resume", "Work", "Dismiss", "Share"):
            action = (ROOT / f"SkyrimNet/actions/mme_{name.lower()}.yaml").read_text()
            self.assertIn(f"executionFunctionName: MME{name}", action)
            self.assertIn(f"Function MME{name}(Actor maid)", script)
            self.assertIn("type: speaker", action)
            self.assertIn("MME.Prompt.IsMaid", action)
            self.assertIn("MMEExt.Orders", action)
            self.assertIn('"MMEExt.Order"', action)
            self.assertEqual(action.count("- type:"), 1)
            self.assertNotIn("customCategory:", action)
            self.assertNotIn("sever_", action.lower())


class Menu(unittest.TestCase):
    def test_tool_catalog_and_papyrus_agree(self):
        api = (SCRIPTS / "MMEExtensionsAPI.psc").read_text()
        version = int(api.split("Int Function GetAPIVersion()", 1)[1].split("Return", 1)[1].split()[0])
        self.assertEqual(version, 37)
        self.assertIn('{"api",%d}' % version, (ROOT / "src/ToolBridge.cpp").read_text())


    def test_menu_coverage(self):
        self.assertTrue(CATALOG.endswith(generate(MENU)))
        rows = inventory(MENU)
        # The leak selector joins landing sound as an enum outside the JSON toggle/slider inventory.
        self.assertEqual(sum(map(len, rows.values())), 295)
        groups, limits = controls(MENU)
        entries = {field: kind for rows in groups.values() for field, kind, _, _ in rows}
        self.assertEqual(len(entries), 307)
        self.assertIn(("enableSmartNarration", "switch", "1", "Smart Narration"), groups["skyrimnet"])
        self.assertIn(("followDistance", "enum", "Normal", "Follow Distance"), groups["general"])
        self.assertIn(("essentialFollowers", "switch", "1", "Essential Followers"), groups["general"])
        self.assertIn(("followerControls", "switch", "1", "Follower Controls"), groups["general"])
        self.assertIn(("leakAtFullness", "switch", "1", "Leak at Fullness"), groups["body"])
        self.assertIn(("milkLeakProvider", "enum", "Original MME", "Milk Leak Effect"), groups["body"])
        self.assertIn(("enableMilkLeaks", "switch", "1", "Enable Milk Leaking"), groups["body"])
        self.assertIn('MMEMenuCatalog.Request("body.milkLeakProvider", "set", choices[index], "MCM")', MENU)
        self.assertIn(("enableMCPNotifications", "switch", "1", "MCP Notifications"), groups["general"])
        self.assertIn(("landingSound", "enum", "Moan Slap (Random)", "Landing Sound"), groups["body"])
        self.assertIn('MMEMenuCatalog.Request("body.landingSound", "set", choices[index], "MCM")', MENU)
        self.assertIn("choices = MMEMovementSounds.LandingOptions()", CATALOG)
        self.assertIn(("landingVolume", "float_slider", "200.0", "Landing Volume"), groups["body"])
        self.assertIn("landingVolume", limits["range|0|300|5|%"])
        self.assertEqual(sum(kind == "switch" for kind in entries.values()), 174)
        for family in ("livingEffect", "dwemerEffect"):
            self.assertEqual(entries[family + "Level"], "switch")
            for gain in ("Milk", "Arousal"):
                self.assertTrue(entries[family + gain].endswith("_slider"))
        self.assertNotIn("patronRequireFullness", entries)
        self.assertIn(("playerPatrons", "switch", "1", "Patrons Approach Me"), groups["prostitution"])
        self.assertIn(("playerPatronTowns", "switch", "1", "Towns Only"), groups["prostitution"])
        self.assertIn(("playerPatronMinutes", "int_slider", "5", "Approach Cooldown"), groups["prostitution"])
        self.assertIn(("playerPatronRange", "int_slider", "2000", "Approach Range"), groups["prostitution"])
        bottle = {name: (kind, default) for name, kind, default, _ in groups["prostitution"] if name.startswith("bottle")}
        self.assertEqual(len(bottle), 10)
        self.assertEqual(bottle["bottleDemandChance"], ("int_slider", "50"))
        self.assertIn("bottleDemandChance", limits["range|0|100|5|%"])
        self.assertEqual(bottle["bottleMinimum"], ("int_slider", "5"))
        self.assertIn("bottleMinimum", limits["range|5|20|1|bottles"])
        for role in ("bottleIndividual", "bottleWholesale"):
            self.assertEqual(bottle[role], ("switch", "1"))
            for suffix, default, spec in (("Chance", "50", "0|100|5|%"), ("Hours", "72", "1|168|1|h"), ("Variation", "24", "0|48|1|h")):
                self.assertEqual(bottle[role + suffix], ("int_slider", default))
                self.assertIn(role + suffix, limits["range|" + spec])
        self.assertIn("playerPatronRange", limits["range|0|5000|200|units"])
        self.assertIn("playerPatronMinutes", limits["range|1|15|1|min"])
        for bonus in ("patronDemandBonus", "patronCrazeBonus", "patronInitiates", "patronSplash", "playerPatronChance"):
            self.assertIn(bonus, limits["range|0|100|5|%"])
            self.assertEqual([row[2] for row in groups["prostitution"] if row[0] == bonus], ["50"])
        self.assertEqual({field for field, kind in entries.items() if kind == "toggle"}, {"enableMMEExtensions"})
        self.assertEqual({field for field, kind in entries.items() if kind.endswith("_slider")},
                         {field for fields in limits.values() for field in fields} | LINKED)
        self.assertIn("armorStripNarrationCooldown", limits["range|0|3600|60|seconds"])
        for options in groups.values():
            self.assertEqual(len(options), len(set(row[-1] for row in options)))
        self.assertIn("String field = row[0]", CATALOG)
        for number in ("Int", "Float"):
            self.assertIn(f"JsonUtil.Unset{number}Value(file, field)", CATALOG)
        self.assertLess(CATALOG.index("If !ValidTick(value, choices)"), CATALOG.index("If !SavePreference("))

    def test_new_rows_require_explicit_review(self):
        row = 'AddToggleOption(MMELocalization.Text("Future"), JsonUtil.GetIntValue(SettingsFile, "future", 0) == 1)'
        menu = MENU.replace("Function DrawGeneralPage()", "Function DrawGeneralPage()\n    " + row)
        self.assertIn("future~toggle~0~Future", generate(menu))
        self.assertIn('String choices = "read_only"', CATALOG)

    def test_menu_refresh_is_shared(self):
        import re
        handlers = MENU.split("Function PreferenceChanged(", 1)[1].split("EndFunction", 1)[0]
        callbacks = re.findall(r'PreferenceChanged\("(\w+)"', MENU)
        self.assertCountEqual(callbacks, re.findall(r'field == "(\w+)"', handlers))
        self.assertIn("menu.PreferenceChanged(field, number == 1)", CATALOG)
        self.assertIn("MMEOriginalSettings.SetSlider(None, field", CATALOG)
        self.assertIn("MMENippleSoreness.SetRadius(number)", CATALOG)
        self.assertIn("MMENippleSoreness.SetLengthEnabled(number == 1)", CATALOG)
        self.assertNotRegex(CATALOG, r"RegisterFor|Utility\.Wait|Debug\.")
        self.assertIn("If MMELog.IsDiagnosticEnabled()\n        MMELog.MasterDiagnostic", CATALOG)


if __name__ == "__main__":
    unittest.main()
