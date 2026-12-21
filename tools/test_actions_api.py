"""Check API 27 boundaries and exercise the shipped slot calculation."""
from pathlib import Path
from types import SimpleNamespace
import unittest

from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Source/Scripts"


def script(name):
    return (SOURCE / f"MME{name}.psc").read_text(encoding="utf-8-sig")


INFO = script("GameInfo")
ACTIONS = script("Actions")
MENU = script("AlertsMCM")


class ActionChecks(unittest.TestCase):
    def test_player_slot_and_mastery_limit(self):
        env = {}
        exec(translate("OpenSlots", "milk", INFO), env)
        slots = env["OpenSlots"]
        self.assertEqual(slots(None), -1)
        milk = SimpleNamespace(IsRunning=lambda: True, MilkMaid=[], Milklvl0fix=lambda: 2)
        self.assertEqual(slots(milk), -1)
        for player in [None, object()]:
            milk.MilkMaid = [player, None, None, None]
            self.assertEqual(slots(milk), 2)
            milk.MilkMaid[3] = object()
            self.assertEqual(slots(milk), 1)
            milk.MilkMaid[1] = milk.MilkMaid[3]
            self.assertEqual(slots(milk), 0)
            milk.MilkMaid = [player, None]
            self.assertEqual(slots(milk), 1)

    def test_no_gameplay_in_queries(self):
        checks = ACTIONS.split("String Function Submit(")[0]
        for text in (INFO, checks):
            self.assertNotRegex(text, r"AddItem|RemoveItem|EquipItem|StorageUtil\.(Set|Adjust)|Utility\.Wait|Debug\.")
        manual = script("SelfMilking").split("String Function GetManualBlockReason(")[1]
        self.assertNotIn("MME_Storage.getMilkCurrent", manual)
        self.assertIn("MMEState.Amount(candidate)", manual)
        self.assertIn("DispatchPending(candidate)", manual.split("EndFunction")[0])
        preview = script("SelfMilking").split("String Function RosterBlockReason(")[1].split("EndFunction")[0]
        self.assertIn("DispatchPending(candidate)", preview)
        cooldown = manual.split("Bool Function DispatchPending(")[1].split("EndFunction")[0]
        self.assertIn('StorageUtil.GetFloatValue(candidate, "MMEExtensions.ManualMilk.DispatchTime"', cooldown)
        self.assertIn("now - previous < 5.0", cooldown)

    def test_confirm_only_the_requested_session(self):
        self.assertIn("MMEMilkingSource.GetLastSession(target) == expected", ACTIONS)
        self.assertIn("SessionResult(target, previous + 1)", ACTIONS)
        self.assertIn("actionSessions[i] == session", MENU)
        self.assertIn('actionStages[slot] != "queued"', MENU)
        self.assertIn('ticket != NextTicket(target, actionName)', MENU)
        self.assertIn("actionActors[slot] != target.GetFormID()", MENU)
        self.assertIn('ModEvent.Create("MMEExtensions_ActionResult")', MENU)
        self.assertIn("UnregisterForModEvent", MENU)
        self.assertNotIn("TryCreateMilkMaidForcedAnimated", ACTIONS)
        self.assertNotRegex(ACTIONS, r"AssignSlot|RemoveItem|changeMilkCurrent|SingleMaidReset")
        self.assertNotIn("RegisterForUpdate", ACTIONS)

    def test_public_and_package_links(self):
        api = script("ExtensionsAPI")
        for name in ("GetActionBlockReason", "CheckAction", "RequestAction", "GetActionResult",
                     "GetMilkInventory", "GetMilkMaidProgress", "GetMilkProductionStatus",
                     "GetNearbyMilkMaids", "GetMilkMaidSlotsAvailable", "GetFeatureAvailability",
                     "GetMilkMaidCreationBlockReason", "GetActiveMilkEffects", "GetMilkCooldowns"):
            self.assertIn("Function " + name + "(", api)
        package = (ROOT / "build-package.ps1").read_text()
        for name in ("MMEActionTests", "MMEGameInfo", "MMEActions"):
            self.assertIn(f'"{name}"', package)
        self.assertIn("MMEActionTests.Check()", script("RegressionTests"))


class Tickets(list):
    def Find(self, value):
        return self.index(value) if value in self else -1


class RequestChecks(unittest.TestCase):
    """Execute the menu's request logic. Only game services and event delivery are simulated."""

    def setUp(self):
        self.clock = 500
        self.sent = []
        self.alarms = []
        self.trace = []
        self.actor = SimpleNamespace(GetFormID=lambda: 14)
        self.other = SimpleNamespace(GetFormID=lambda: 21)
        self.session = SimpleNamespace(GetCurrentSession=lambda actor: 0, GetLastSession=lambda actor: 0)
        self.events = SimpleNamespace(Create=lambda name: 1, PushForm=lambda *args: None,
                                      PushString=lambda *args: None, Send=lambda handle: self.sent.append(handle) or True)
        epochs = iter((21, 21, 44))  # A repeated random draw must still invalidate the previous ID.
        self.locks = {"MME.Actions.Lock"}
        self.callbacks = {}
        env = self.env = dict(
            ClearPosePreview=lambda:None, MMEPatronService=SimpleNamespace(UpgradeMinimum=lambda:None), Parent=SimpleNamespace(OnGameReload=lambda: None), Self=self, Tickets=Tickets, actionEpoch=0,
            RegisterForModEvent=self.callbacks.__setitem__,
            UnregisterForModEvent=lambda name: self.callbacks.pop(name, None),
            StorageUtil=SimpleNamespace(UnsetIntValue=lambda owner, key: self.locks.discard(key),
                                       GetIntValue=lambda *args: 2),
            Utility=SimpleNamespace(GetCurrentRealTime=lambda: self.clock, RandomInt=lambda low, high: next(epochs)),
            MMEActions=SimpleNamespace(), MMEMilkingSource=self.session, ModEvent=self.events,
            Game=SimpleNamespace(GetFormEx=lambda form: self.actor if form == 14 else None),
            MMELog=SimpleNamespace(IsDiagnosticEnabled=lambda: False, MasterDiagnostic=self.trace.append))
        self.session.Alarm = lambda *args: self.alarms.append(args)

        # Convert the reload event to a function for the shared Papyrus test translator.
        reload = MENU.split("Event OnGameReload()", 1)[1].split("EndEvent", 1)[0]
        source = "Function Reload()" + reload + "EndFunction\n" + MENU
        source = source.replace("new String[8]", 'Tickets([""] * 8)')
        for name, params in (("Reload", ""), ("ResetActionRequests", ""), ("NextTicket", "target, actionName"),
                             ("RequestBusy", "slot"), ("CheckRequest", "target, actionName"),
                             ("RequestResult", "target, ticket"), ("ReserveRequest", "target, actionName, ticket, fromTool=False"),
                             ("SessionResult", "target, expected")):
            code = translate(name, params, ACTIONS if name == "SessionResult" else source)
            # Papyrus converts numbers following a string to text.
            for term in ("actionEpoch", "(actionSerial + 1)", "target.GetFormID()", "actionActors[slot]",
                         "expected", "amount", "bottles"):
                code = code.replace(" + " + term, " + str(" + term + ")")
            if name in ("ResetActionRequests", "ReserveRequest"):
                code = code.replace("\n", "\n    global actionEpoch, actionSerial, actionTickets, actionNames, "
                                    "actionStages, actionActors, actionSessions, actionTimes, actionFromTool\n", 1)
            exec(code, env)
        env["MMEActions"].Check = self.check = env["CheckRequest"]
        env["MMEActions"].SessionResult = env["SessionResult"]
        self.reserve = env["ReserveRequest"]
        self.result = env["RequestResult"]
        env["Reload"]()

    def submit(self, actor, action="self_milk"):
        reply = self.check(actor, action)
        self.assertTrue(reply.startswith("stage=ready|requestId="), reply)
        ticket = reply.split("requestId=")[1]
        self.assertTrue(self.reserve(actor, action, ticket).startswith("stage=queued|"))
        return ticket

    def test_tool_notification_ownership_survives_a_duplicate_request(self):
        first = self.submit(self.actor)
        self.reserve(self.actor, "self_milk", first, True)
        self.assertEqual(self.env["actionFromTool"][0], 0)
        second = self.check(self.other, "self_milk").split("requestId=")[1]
        self.reserve(self.other, "self_milk", second, True)
        self.reserve(self.other, "self_milk", second, False)
        self.assertEqual(self.env["actionFromTool"][1], 1)
        self.env["ResetActionRequests"]()
        self.assertEqual(self.env["actionFromTool"], [0] * 8)

    def test_duplicate_wrong_actor_wrong_action_and_master_logging(self):
        ticket = self.submit(self.actor)
        for _ in range(1000):
            self.assertTrue(self.reserve(self.actor, "self_milk", ticket).startswith("stage=queued|"))
        self.assertEqual(self.reserve(self.other, "self_milk", ticket), "stage=unknown")
        self.assertEqual(self.reserve(self.actor, "create_maid", ticket), "stage=unknown")
        self.assertTrue(self.check(self.actor, "create_maid").startswith("stage=blocked"))
        self.assertEqual(len(self.sent), 1)
        self.assertEqual(self.trace, [])
        self.env["MMELog"].IsDiagnosticEnabled = lambda: True
        other = self.submit(self.other)
        self.assertEqual(len(self.trace), 1)
        self.assertIn(other, self.trace[0])

    def test_creation_serializes_across_actors_and_times_out(self):
        ticket = self.submit(self.actor, "create_maid")
        for stage in ("queued", "running"):
            self.env["actionStages"][0] = stage
            for age, busy in ((-1, False), (0, True), (119.99, True), (120, False)):
                self.clock = 500 + age
                self.assertEqual(self.check(self.other, "create_maid").startswith("stage=blocked"), busy)
                self.assertEqual(self.result(self.actor, ticket).startswith("stage=unconfirmed"), not busy)
        self.submit(self.other, "create_maid")

    def load_save(self):
        # SkyUI can skip its reload callback. Execute the actual player alias entry point.
        event = script("DrinkTracker").split("Event OnPlayerLoadGame()", 1)[1].split("EndEvent", 1)[0]
        source = "Function PlayerLoad()" + event + "EndFunction"
        source = source.replace("MMEAlertsMCM requestHost", "Actor requestHost")
        source = source.replace("MMEReverseLevel reverseService", "Actor reverseService")
        env = self.env
        env["MMEActions"].Host = lambda: SimpleNamespace(ResetActionRequests=env["ResetActionRequests"])
        env["MMEReverseLevel"] = SimpleNamespace(GetService=lambda: None)
        env["StorageUtil"].SetIntValue = env["StorageUtil"].SetFloatValue = lambda *args: None
        env["RegisterNativeDrink"] = lambda: None
        exec(translate("PlayerLoad", "", source), env)
        env["PlayerLoad"]()

    def test_rolling_back_before_submission_invalidates_unused_id(self):
        old = self.check(self.actor, "create_maid").split("requestId=")[1]
        self.load_save()
        fresh = self.check(self.actor, "create_maid").split("requestId=")[1]
        self.assertNotEqual(old, fresh)
        self.assertIn("Stale request", self.reserve(self.actor, "create_maid", old))
        self.assertEqual(self.sent, [])
        self.assertEqual(self.submit(self.actor, "create_maid"), fresh)

    def test_reload_clears_lock_and_rejects_old_tickets(self):
        ticket = self.submit(self.actor)
        self.locks.add("MME.Actions.Lock")
        self.callbacks["MME_MilkingDone"] = "old"
        self.load_save()
        self.assertFalse(self.locks)
        self.assertNotIn("MME_MilkingDone", self.callbacks)
        self.assertEqual(self.callbacks["MMEExtensions_RunAction"], "OnRequestedAction")
        self.assertEqual(self.result(self.actor, ticket), "stage=unknown")
        self.assertIn("Stale request", self.reserve(self.actor, "self_milk", ticket))
        fresh = self.submit(self.actor)
        self.assertNotEqual(fresh, ticket)
        self.env["Reload"]()
        self.assertTrue(self.result(self.actor, fresh).startswith("stage=queued|"))
        self.assertEqual(len(self.sent), 2)

    def test_slot_wrap_keeps_live_work_and_rejects_evicted_tickets(self):
        ticket = self.submit(self.actor)
        for form in range(1, 8):
            self.submit(SimpleNamespace(GetFormID=lambda form=form: form))
        self.assertTrue(self.check(self.other, "self_milk").startswith("stage=blocked"))
        self.clock += 120
        self.submit(self.other)
        self.assertEqual(self.result(self.actor, ticket), "stage=unknown")
        self.assertIn("Stale request", self.reserve(self.actor, "self_milk", ticket))
        self.assertEqual(len(self.sent), 9)

    def test_send_failure_alarms_once_and_does_not_retry(self):
        self.events.Send = lambda handle: False
        ticket = self.check(self.actor, "self_milk").split("requestId=")[1]
        for _ in range(2):
            self.assertTrue(self.reserve(self.actor, "self_milk", ticket).startswith("stage=failed|"))
        self.assertEqual(len(self.alarms), 1)
        self.assertEqual(self.trace, [])

    def test_completion_requires_same_session_and_method_even_during_read(self):
        ticket = self.submit(self.actor)
        self.env["actionStages"][0] = "started"
        self.env["actionSessions"][0] = 7
        self.session.GetCurrentSession = lambda actor: 7
        self.session.GetCurrentMethod = lambda actor: 1
        self.assertTrue(self.check(self.actor, "self_milk").startswith("stage=blocked"))
        self.assertIn("stage=started|session=7|", self.result(self.actor, ticket))
        self.session.GetCurrentSession = lambda actor: 0
        self.session.GetLastNetMilkRemoved = lambda actor: 2.5
        self.session.MethodName = lambda method: "manual"
        for method, last, expected in ((1, [7, 7], "completed"), (3, [7, 7], "completed"),
                                       (2, [7], "unconfirmed"), (1, [7, 8], "unconfirmed"),
                                       (1, [8], "unconfirmed")):
            self.session.GetLastMethod = lambda actor: method
            self.session.GetLastSession = lambda actor: last.pop(0)
            result = self.result(self.actor, ticket)
            self.assertTrue(result.startswith("stage=" + expected + "|"), result)
            if expected == "completed":
                self.assertIn("session=7|method=manual|netRemoved=2.5|bottles=2", result)


class SceneToolChecks(unittest.TestCase):
    ticket = "s101.1000001.-2.20.OStim.Random"

    def setUp(self):
        self.lock = 0
        self.calls = []
        self.owned = None

        def adjust(owner, key, delta):
            self.assertEqual(key, "MME.Actions.Lock")
            self.lock += delta
            return self.lock

        def check(source, drinker, epoch, ticket="", inspect=False):
            if inspect:
                return "stage=ready|assets=found"
            self.calls.append((source, drinker, epoch, ticket))
            if ticket:
                self.owned = ticket
                return "stage=accepted"
            return "stage=ready"

        def result(ticket, cancel=False, inspect=False):
            if self.owned != ticket:
                return "stage=unknown"
            if inspect:
                self.assertFalse(cancel)
                return "stage=started|sourceNode=matched"
            return "stage=aborted" if cancel else "stage=accepted"

        host = SimpleNamespace(ToolSceneCheck=check, ToolSceneResult=result)
        env = self.env = dict(
            actionEpoch=101, regressionRunning=False, Self=self, Host=lambda: host,
            MMEActions=SimpleNamespace(Resolve=int),
            StorageUtil=SimpleNamespace(AdjustIntValue=adjust),
            StringUtil=SimpleNamespace(Split=str.split),
            MMEDevQuickStart=SimpleNamespace(Enabled=lambda: False),
            MMERegressionTests=SimpleNamespace(RunAll=lambda: "ran"),
        )
        code = MENU.replace('MMEDebug service = Game.GetFormFromFile(0x800, "MMEAlert.esp") as MMEDebug',
                            "Actor service = Host()").replace('"s" + actionEpoch', '"s" + str(actionEpoch)')
        exec(translate("SceneTool", "toolKey, operation, value='-'", code), env)
        body = translate("RunDeveloperRegression", "showReport=False", code)
        exec(body.replace("\n", "\n    global regressionRunning\n", 1), env)
        self.call = env["SceneTool"]

    def test_inspection_never_dispatches(self):
        self.assertEqual(self.call(self.ticket, "scene_diagnostics"), "stage=ready|assets=found")
        self.assertIsNone(self.owned)
        self.owned = self.ticket
        self.assertEqual(self.call(self.ticket, "scene_diagnostics"), "stage=started|sourceNode=matched")
        self.assertEqual(self.call(self.ticket.replace("101", "100"), "scene_diagnostics"), "stage=unknown")
        self.assertFalse(self.calls)
        self.assertEqual(self.lock, 0)

    def test_check_and_replay_dispatch_once(self):
        self.assertEqual(self.call("-2", "scene_check", "20"), "stage=ready")
        self.assertIsNone(self.owned)
        for _ in range(2):
            self.assertEqual(self.call(self.ticket, "scene_start"), "stage=accepted")
        self.assertEqual(self.calls, [(-2, 20, 101, ""), (-2, 20, 101, self.ticket)])
        self.assertEqual(self.lock, 0)

    def test_stale_foreign_and_busy_requests(self):
        self.owned = self.ticket
        for operation in ("scene_start", "scene_status", "scene_cancel"):
            self.assertEqual(self.call(self.ticket.replace("101", "100"), operation), "stage=unknown")
        self.assertEqual(self.call(self.ticket.replace("-2", "-3"), "scene_cancel"), "stage=unknown")
        self.lock = 1
        self.assertTrue(self.call(self.ticket, "scene_cancel").startswith("stage=busy"))
        self.assertEqual(self.call(self.ticket, "scene_status"), "stage=accepted")
        self.assertEqual(self.lock, 1)
        self.lock = 0
        self.assertEqual(self.call(self.ticket, "scene_cancel"), "stage=aborted")
        self.assertEqual(self.lock, 0)
        self.assertFalse(self.calls)

    def test_regression_is_opt_in_and_single_run(self):
        self.assertTrue(self.call("-", "regression").startswith("stage=blocked"))
        self.env["MMEDevQuickStart"].Enabled = lambda: True
        self.env["regressionRunning"] = True
        self.assertTrue(self.call("-", "regression").startswith("stage=busy"))
        self.env["regressionRunning"] = False
        self.assertEqual(self.call("-", "regression"), "ran")
        self.assertFalse(self.env["regressionRunning"])


if __name__ == "__main__":
    unittest.main()
