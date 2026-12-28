"""Exercise the shipped Papyrus decisions with two characters and an in-memory save."""
import ast
import re
import unittest
from types import SimpleNamespace as NS
from unittest.mock import Mock

from test_mcm_settings import script
from test_tentacle_tiers import translate


class PapyrusArray(list):
    def Find(self, value, start=0):
        try:
            return self.index(value, start)
        except ValueError:
            return -1


class StringAddition(ast.NodeTransformer):
    """Papyrus lets a status message include numbers and booleans."""
    def visit_BinOp(self, node):
        self.generic_visit(node)
        if isinstance(node.op, ast.Add):
            return ast.Call(ast.Name("add", ast.Load()), [node.left, node.right], [])
        return node


def add(left, right):
    if isinstance(left, str) or isinstance(right, str):
        return str(left) + str(right)
    return left + right


def load(env, owner, signatures):
    source = script(owner)
    source = re.sub(r"(?m)^(\s*)(MMEDungeonSurprise|MMEReverseLevel|Shout|Armor) ", r"\1", source)
    source = re.sub(r" as (MMEDungeonSurprise|Shout)\b", "", source)
    source = re.sub(r'(\w+(?:\[i\])?|\(value == "Auto"\)) as Int', r'int(\1)', source)
    source = source.replace("Float amount = value as Float", "Float amount = number(value)")
    source = re.sub(r"Return (.+) as String", r"Return str(\1)", source)
    source = re.sub(r"\+ (![\w.]+\(\w+(?:\.\w+)?\))", r"+ (\1)", source)
    for name, args in signatures.items():
        tree = StringAddition().visit(ast.parse(translate(name, args, source)))
        exec(compile(ast.fix_missing_locations(tree), owner + "." + name, "exec"), env)


def number(value):
    try:
        return float(value)
    except ValueError:
        return 0.0


def same(a, b):
    try:
        return float(a) == float(b)
    except ValueError:
        return a == b


def allowed(value, choices):
    if choices.startswith("range|"):
        _, low, high, _, _ = choices.split("|")
        return float(low) <= float(value) <= float(high)
    return value in choices.split("|")


def environment():
    return dict(add=add, number=number,
                Utility=NS(CreateStringArray=lambda n: PapyrusArray([""] * n)),
                StringUtil=NS(Find=str.find, Split=str.split,
                              Substring=lambda s, i, n=None: s[i:] if n is None else s[i:i+n]),
                MMEExtensionsNative=NS(SameToolValue=same, ToolValueAllowed=allowed,
                                       GetMovementSlapSession=lambda: 1))


class OriginalMenu(unittest.TestCase):
    def setUp(self):
        self.milk = NS(MilkMaid=[None, object(), None, object(), object()],
                       TimesMilkedMult=50, MilkE=NS(InitializeMilkProperties=Mock()))
        self.menu = NS(ShowMessage=Mock(), ForcePageReset=Mock())
        self.env = environment()
        self.env.update(Resolve=lambda: self.milk, Failure=Mock(), MMELog=NS(MasterDiagnostic=Mock()),
                        StorageUtil=NS(GetFloatValue=lambda *_: 9.0, SetFloatValue=Mock()),
                        MMELocalization=NS(Text=str))
        load(self.env, "MMEOriginalControls", {"HasSlots": "milk,mastery"})
        self.env["MMEOriginalControls"] = NS(HasSlots=self.env["HasSlots"])
        load(self.env, "MMEOriginalSettings", {"DifficultyIndex": "milk", "SetDifficulty": "menu,index",
                                              "Read": "milk,settingName", "SliderSpec": "milk,settingName",
                                              "SetSlider": "menu,settingName,value"})

    def test_confirming_current_speed_does_not_reroll_the_market(self):
        self.env["SetDifficulty"](self.menu, 3)
        self.milk.MilkE.InitializeMilkProperties.assert_not_called()
        self.env["SetDifficulty"](self.menu, 4)
        self.assertEqual(self.milk.TimesMilkedMult, 25)
        self.milk.MilkE.InitializeMilkProperties.assert_called_once()

    def test_mastery_cannot_drop_below_three_occupied_npc_slots(self):
        self.env["SetSlider"](self.menu, "Mastery", 4)
        self.menu.ShowMessage.assert_called_once()
        self.env["StorageUtil"].SetFloatValue.assert_not_called()
        self.env["SetSlider"](self.menu, "Mastery", 5)
        self.env["StorageUtil"].SetFloatValue.assert_called_once_with(None, "MME.Progression.Level", 5)


class Settings(unittest.TestCase):
    def setUp(self):
        self.saved = {}
        self.writes = []
        self.values = {"a.x": "On", "a.y": "Off", "a.z": "Off"}
        self.env = environment()
        self.env.update(MMEMCMSettings=NS(Request=self.request),
                        StorageUtil=NS(GetStringValue=lambda _, k, default="": self.saved.get(k, default),
                                       SetStringValue=lambda _, k, v: self.saved.update({k: v})))
        load(self.env, "MMESettingsGroup", {"Add": "items,entry", "Preset": "name",
                                            "Run": "mode,packed,applyChange"})
        self.group = self.env["Run"]

    def request(self, key, op, value, origin):
        self.assertEqual(origin, "Tool")
        if op == "describe":
            return f"switch|{self.values[key]}|Off|Test|writable" if key in self.values else "unknown_key"
        if op == "choices":
            return "Off|On"
        if op == "set":
            self.writes.append(key)
            self.values[key] = value
        else:
            self.assertEqual(op, "get")
        return self.values[key]

    def test_preview_and_invalid_last_key_never_write(self):
        self.assertIn("changes=2", self.group("batch", "1a.x=Off,a.y=On", False))
        for items in ("a.x=Off,a.y=bad", "a.x=Off,a.x=On", "a.x=Off,b.missing=On"):
            self.assertIn("stage=blocked", self.group("batch", "1" + items, True))
        self.assertFalse(self.saved or self.writes)

    def test_snapshot_round_trip_with_only_stored_values(self):
        self.assertIn("verified=True", self.group("capture", "3a.x,a.y", True))
        self.assertFalse(self.writes)
        self.assertIn("written=2", self.group("batch", "1a.x=Off,a.y=On", True))
        self.assertIn("stage=blocked", self.group("restore", "2-", True))
        self.values["a.z"] = "On"
        # Discard the original session. Only stored strings and setting values survive.
        snapshot, settings = self.saved.copy(), self.values.copy()
        self.setUp()
        self.saved, self.values = snapshot, settings
        self.assertIn("written=2", self.group("restore", "3-", True))
        self.assertEqual(self.values, {"a.x": "On", "a.y": "Off", "a.z": "On"})
        self.assertIn("written=2", self.group("undo", "1-", True))
        self.assertEqual(self.values, {"a.x": "Off", "a.y": "On", "a.z": "On"})

    def test_stale_key_stops_and_undo_only_touches_prior_writes(self):
        def race(*args):
            result = self.request(*args)
            if args[:2] == ("a.x", "set"):
                self.values["a.y"] = "On"
            return result
        self.env["MMEMCMSettings"].Request = race
        reply = self.group("batch", "1a.x=Off,a.y=On,a.z=On", True)
        self.assertIn("stage=interrupted", reply)
        self.assertIn("written=1", reply)
        self.env["MMEMCMSettings"].Request = self.request
        self.assertIn("verified=True", self.group("undo", "1-", True))
        self.assertEqual(self.writes, ["a.x", "a.x"])
        self.assertEqual(self.values["a.y"], "On")

    def test_reload_and_missing_undo_storage_stop_before_write(self):
        session = self.env["MMEExtensionsNative"]
        session.GetMovementSlapSession = Mock(side_effect=[1, 2])
        self.assertIn("stage=interrupted", self.group("batch", "1a.x=Off", True))
        session.GetMovementSlapSession = lambda: 2
        self.env["StorageUtil"].SetStringValue = lambda *_: None
        self.assertIn("stage=partial", self.group("batch", "1a.x=Off", True))
        self.assertFalse(self.writes)

    def test_failed_readback_is_not_success(self):
        self.env["MMEMCMSettings"].Request = lambda *args: (
            args[2] if args[1] == "set" else self.request(*args))
        reply = self.group("batch", "1a.x=Off,a.y=On", True)
        self.assertIn("stage=partial|verified=False|written=0", reply)
        self.assertEqual(self.saved["MME.Support.Settings.Undo"], "a.x=On")


class Character:
    def __init__(self, ref):
        self.ref = ref
        self.milk = 8
        self.level = 3
        self.soreness = 4
        self.locked = True

    def GetFormID(self):
        return self.ref


class Characters(unittest.TestCase):
    def setUp(self):
        self.player, self.npc = Character(20), Character(77)
        self.milk = NS(MilkFlag=True, IsRunning=lambda: True, MilkSlave=[None],
                       MilkMaid=PapyrusArray([self.player, self.npc]), BreastScaleLimit=True, MaidLvlCap=False)
        self.env = environment()
        self.env["Utility"].GetCurrentGameTime = lambda: 123
        self.env.update(
            Game=NS(GetPlayer=lambda: self.player),
            StorageUtil=NS(GetFormValue=lambda *_: None, SetFloatValue=Mock(), AdjustIntValue=Mock(),
                           SetIntValue=lambda who, key, v: setattr(who, "soreness", v),
                           FormListAdd=Mock()),
            MMEState=NS(Milk=lambda: self.milk, Unavailable=lambda who: "", Role=lambda *_: "maid",
                        Amount=lambda a: a.milk, Capacity=lambda a: (2 + a.level) * 2, Label=str),
            MME_Storage=NS(getMaidLevel=lambda a: a.level, getMilkMaxBasevalue=lambda a: 2,
                           getMilkMaxScalefactor=lambda a: 1, getBreastRows=lambda a: 1,
                           setMaidLevel=lambda a, v: setattr(a, "level", v),
                           setMilkCurrent=lambda a, v, _: setattr(a, "milk", v)),
            MMEExtensionsAPI=NS(GetMilkMaidLevel=lambda a: a.level,
                                 ReleaseTimedArmor=lambda a: not setattr(a, "locked", False)),
            MMENippleSoreness=NS(Enabled=lambda: True, Level=lambda a: a.soreness, Observe=Mock(return_value=True)),
            MMEAnimationSafety=NS(GetStartBlockReason=lambda *_: ""),
            MMEForcedMilkDrink=NS(IsEligibleActor=lambda a: True),
            MMETimedArmorLock=NS(IsLocked=lambda a: a.locked, ReleaseQuiet=lambda a,source: not setattr(a, "locked", False)),
            MMEArmorRemoval=NS(RequestActorRemoval=Mock(return_value=True)), Refresh=Mock())
        load(self.env, "MMEMaidDetails", {"Key": "field"})
        self.env["MMEMaidDetails"] = NS(Key=self.env["Key"])
        load(self.env, "MMEMaidAdjustment", {"Ready": "who,milk", "DataBlock": "who,milk,level", "Choices": "who,milk,field",
                                             "Read": "who,field", "Change": "who,field,value,applyChange"})
        load(self.env, "MMESupport", {"Recover": "who,actionName"})
        self.change = self.env["Change"]
        self.recover = self.env["Recover"]

    def inspector(self):
        load(self.env, "MMESupport", {"Inspect": "who"})
        load(self.env, "MMEGameInfo", {"DescribeProgress": "target,milk,level"})
        self.env["MMEGameInfo"] = NS(DescribeProgress=self.env["DescribeProgress"])
        self.env["MMEMaidAdjustment"] = NS(DataBlock=self.env["DataBlock"], Read=lambda *_: "Auto")
        self.npc.Is3DLoaded = lambda: True
        self.milk.MilkPoll, self.milk.MilkProdMod, self.milk.TimesMilkedMult = 3, 100, 10
        state = self.env["MMEState"]
        state.DescribeActor = lambda who, milk, role: "state=" + role
        state.StoredLevel = lambda who: who.level
        state.Role = Mock(return_value="maid")
        self.env["StorageUtil"].GetFloatValue = lambda who, key, default: default
        self.env["MMEArmorRemoval"].MissingArmorReason = Mock(return_value="no armor")
        self.env["MMEAnimationSafety"].GetStartBlockReason = Mock(return_value="")
        self.env["MMEAnimationSafety"].ExternalResetBlockReason = Mock(return_value="combat took control")
        return self.env["Inspect"]

    def test_troubleshoot_shares_checks_within_one_report_only(self):
        inspect = self.inspector()
        safety = self.env["MMEAnimationSafety"]
        report = inspect(self.npc)
        self.assertIn("state=maid|progress=unknown|nextLevelAt=40", report)
        self.assertIn("|changeBlock=|movementBlock=|armorBlock=no armor", report)
        self.env["MMEState"].Role.assert_called_once()
        safety.GetStartBlockReason.assert_called_once_with(self.npc, self.milk, False)
        safety.ExternalResetBlockReason.assert_not_called()
        safety.GetStartBlockReason.return_value = "in combat"
        self.assertIn("|changeBlock=in combat|movementBlock=combat took control|armorBlock=in combat", inspect(self.npc))
        self.env["MMEArmorRemoval"].MissingArmorReason.assert_called_once()
        self.assertIn("stage=blocked", self.change(self.npc, "milk", "1", True))
        self.assertEqual(self.npc.milk, 8)

    def test_troubleshoot_preserves_bad_slots_and_unloaded_actor_reasons(self):
        inspect = self.inspector()
        self.milk.MilkMaid.append(self.npc)
        self.assertIn("changeBlock=Check duplicate or misplaced Maid slots", inspect(self.npc))
        self.npc.Is3DLoaded = lambda: False
        report = inspect(self.npc)
        self.assertIn("changeBlock=Load the living adult character first", report)
        self.assertNotIn("movementBlock=", report)
        self.env["MMEState"].Unavailable = lambda who: "deleted"
        self.assertEqual(inspect(self.npc), "state=deleted")

    def test_units_fullness_and_soreness_target_one_maid(self):
        for field, value in [("milk", "3"), ("percent", "75"), ("soreness", "1")]:
            self.assertIn("verified=True", self.change(self.npc, field, value, True))
        self.assertEqual((self.npc.milk, self.npc.soreness), (7.5, 1))
        self.assertEqual((self.player.milk, self.player.soreness), (8, 4))
        self.assertIn("unchanged", self.change(self.npc, "soreness", "1", True))
        self.env["MMENippleSoreness"].Observe.assert_called_once_with(self.npc, 1)

    def test_preview_warns_and_invalid_values_do_not_write(self):
        self.assertIn("mayLoseMilk=True", self.change(self.npc, "level", "1", False))
        for field, value in [("soreness", "0"), ("percent", "101"), ("milk", "11")]:
            self.assertIn("stage=blocked", self.change(self.npc, field, value, True))
        self.assertEqual((self.npc.level, self.npc.soreness, self.npc.milk), (3, 4, 8))
        self.env["Refresh"].assert_not_called()

    def test_duplicate_misplaced_or_stale_actor_is_blocked(self):
        for roster in ([self.npc], [self.player], [self.player, self.npc, self.npc]):
            self.milk.MilkMaid = PapyrusArray(roster)
            self.assertIn("stage=blocked", self.change(self.npc, "milk", "1", True))
        self.milk.MilkMaid = PapyrusArray([self.player, self.npc])
        self.env["Read"] = Mock(side_effect=["8", "7"])
        self.assertIn("stage=blocked", self.change(self.npc, "milk", "1", True))
        self.assertEqual(self.npc.milk, 8)

    def test_only_the_confirmed_maid_is_removed(self):
        self.npc.GetDisplayName = lambda: "Lydia"
        roster = self.milk.MilkMaid
        self.env["MMEState"].Role = lambda actor, _: "maid" if actor in roster else "unregistered"
        self.milk.SingleMaidReset = lambda actor: roster.remove(actor)
        self.assertIn("warning=", self.change(self.npc, "registration", "remove", False))
        self.assertEqual(roster, [self.player, self.npc])
        self.assertEqual(self.change(self.npc, "registration", "all", True), "invalid")
        self.assertIn("verified=True", self.change(self.npc, "registration", "remove", True))
        self.assertEqual(roster, [self.player])

    def test_unlock_is_not_removal_or_player_recovery(self):
        request = self.env["MMEArmorRemoval"].RequestActorRemoval
        self.assertIn("verified=True", self.recover(self.npc, "unlock"))
        self.assertTrue(self.player.locked)
        self.assertFalse(self.npc.locked)
        self.assertIn("stage=unchanged", self.recover(self.npc, "unlock"))
        self.assertIn("stage=blocked", self.recover(self.npc, "forget"))
        request.assert_not_called()
        self.assertIn("stage=queued", self.recover(self.npc, "armor"))
        request.assert_called_once_with(self.npc, "Requested recovery", True)

    def test_support_waits_for_requests_and_uses_the_logging_switch(self):
        for owner in ("MMEMaidAdjustment", "MMESupport", "MMEOriginalControls", "MMESettingsGroup"):
            self.assertNotRegex(script(owner), r"(?i)RegisterFor(Single)?Update|Utility\.Wait|Debug\.Trace")
        self.assertIn('MMELog.MasterDiagnostic("[MME Tools] start ', script("MMESupport"))
        self.assertIn('MMELog.MasterDiagnostic("[MME Tools] end ', script("MMESupport"))

    def test_active_trap_blocks_other_recovery(self):
        trap = NS(HoldsActor=lambda a: a == self.npc, RecoverFor=lambda a: False)
        self.env["StorageUtil"].GetFormValue = lambda *_: trap
        self.assertIn("stage=blocked", self.recover(self.npc, "unlock"))
        self.assertIn("stage=blocked", self.recover(self.player, "trap"))
        self.assertTrue(self.npc.locked)


if __name__ == "__main__":
    unittest.main()
