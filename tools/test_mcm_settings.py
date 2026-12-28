"""Check the three MCM owners and both entry points without changing a save."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Source/Scripts"


def script(name):
    return (SOURCE / (name + ".psc")).read_text(encoding="utf-8-sig")


class MenuSettings(unittest.TestCase):
    def test_armor_upgrade_and_independent_gains(self):
        folder = Path(__file__).resolve().parents[1] / "Source/Scripts"
        script = lambda name: (folder / (name + ".psc")).read_text(encoding="utf-8-sig")
        load = script("MMEAlertsController").split("Event OnNativeLifecycle",1)[1].split("EndEvent",1)[0]
        self.assertIn("MMEMilkBoost.EnsureArmorDefaults()",load.split('If reason == "load"',1)[1].split("RegisterLeakEvents()",1)[0])
        boost = script("MMEMilkBoost")
        initialize = boost.split("Function EnsureArmorDefaults()",1)[1].split("EndFunction",1)[0]
        self.assertLess(initialize.index('"armorGainsInitialized", 0'), initialize.index("SeedFamily("))
        self.assertIn('If !JsonUtil.HasFloatValue(file, family + "Milk")',boost)
        for owner,family in (("MMETentacleEffects","livingEffect"),("MMEDwemerEffects","dwemerEffect")):
            code = script(owner)
            self.assertIn(f'ApplyArmorGain(candidate, "{family}")',code)
            self.assertIn(f'"{family}Arousal"',code)
            self.assertIn("arousalGain > 0.0 &&",code)
            self.assertNotIn("ApplyMilkDrinkBonusForActor(",code)
            self.assertNotIn("ApplyConfiguredMilkArousalForActor(",code)

    def test_generated_menu_reference(self):
        from mcm_reference import outputs, settings
        for path, data in outputs().items():
            self.assertEqual(path.read_text(encoding="utf8"), data, path.name)
        rows = settings()
        self.assertEqual(len(rows), 365)
        self.assertTrue(all(all(row) for row in rows))
        self.assertEqual([row[1] for row in rows if row[5] == "Read only"], ["general.enableMMEExtensions"])
        self.assertEqual(sum(row[-1] == "This save" for row in rows), 62)
        self.assertIn(("Normal", "Close / Normal / Far", "This save"), [r[4:] for r in rows if r[1] == "general.followDistance"])
        self.assertIn(("general.essentialFollowers", "This save"), [(row[1], row[-1]) for row in rows])
        self.assertIn(("general.followerControls", "This save"), [(row[1], row[-1]) for row in rows])
        self.assertEqual([r[4] for r in rows if r[1] == "prostitution.playerPatrons"], ["On"])

    def test_patron_settings_wake_scheduler_after_changed_save(self):
        catalog = script("MMEMenuCatalog")
        request = catalog.split("String Function Request(", 1)[1].split("EndFunction", 1)[0]
        wake = 'menu.SendModEvent("MMEExt_PlayerPatronsChanged")'
        self.assertEqual(request.count(wake), 1)
        menu = script("MMEAlertsMCM")
        self.assertIn('MMEMenuCatalog.Request("general.enablePatronEncounters", "flip", "", "MCM")', menu)
        self.assertIn('MMEMenuCatalog.Request("prostitution.playerPatrons", "set", "On", "MCM")', menu)
        master = menu.split('JsonUtil.SetIntValue(SettingsFile, "enableMMEExtensions", value)', 1)[1].split('EndEvent', 1)[0]
        self.assertIn('SendModEvent("MMEExt_PlayerPatronsChanged")', master)
        self.assertLess(request.index("If current == value"), request.index("If !SavePreference("))
        self.assertLess(request.index('Return "save_failed"'), request.index(wake))
        self.assertIn('If field == "playerPatrons" || field == "playerPatronMinutes" || field == "playerPatronRange" || field == "enablePatronEncounters" || field == "bottleIndividual" || field == "bottleWholesale"\n            ' + wake, request)
        self.assertIn('field == "patronSplash" && Game.GetModByName("MMESprayTest.esp") == 255', catalog)

    def test_both_routes_share_the_allowlist(self):
        core = script("MMEMCMSettings")
        keys = re.findall(r'Return "([^"]+)"', core.split("EndFunction")[0])
        self.assertEqual(keys, ["feeding.animation", "logging.papyrus", "traps.chestChance"])
        self.assertIn('MMEMCMSettings.Request(settingKey, operation, value, "SkyLink")', script("MMESkyLinkMCM"))
        menu = script("MMEAlertsMCM")
        self.assertIn('MMEMCMSettings.Request(settingKey, operation, value, "SkyrimNet")', menu)
        self.assertIn('MMESettingReply = requestId + "|" + answer', menu)
        self.assertNotRegex(core, r"JsonUtil\.Set\w+\(\w+, settingKey|RegisterFor|Utility\.Wait|Debug\.")
        self.assertIn('"MMEMCMSettings"', (ROOT / "build-package.ps1").read_text())
        self.assertIn('MMESkyLinkMCMTests.Check()', script("MMERegressionTests"))

    def test_named_tool_dispatch_and_confirmation_gate(self):
        from types import SimpleNamespace as NS
        from test_tentacle_tiers import translate

        calls, traces = [], []
        plan = []
        native = NS(PlanTool=lambda *args: plan, FinishTool=lambda name, args, replies: replies)
        def dispatch(*args):
            calls.append(args)
            return args[1]

        notices = []
        env = dict(MMEExtensionsNative=native, MMEMCMSettings=NS(Request=dispatch),
                   MMEToolNotifications=NS(Rejected=notices.append, Result=lambda *args: notices.append(args)),
                   MMELog=NS(MasterDiagnostic=traces.append),
                   Utility=NS(CreateStringArray=lambda count: [""] * int(count)))
        exec(translate("RunTool", "toolName, arguments", script("MMEExtensionsAPI")), env)
        run = env["RunTool"]
        for invalid in ([], ["key", "operation"], ["x"] * 42, ['{"error":"confirm"}']):
            plan[:] = invalid
            self.assertIn("error", run("mme_set_setting", "{}"))
        self.assertEqual((calls, traces), ([], []))
        self.assertEqual(notices, ["mme_set_setting"] * 4)
        plan[:] = ["logging.papyrus", "set", "On", "logging.papyrus", "get", "-"]
        self.assertEqual(run("mme_set_setting", "checked"), ["set", "get"])
        self.assertEqual(calls, [("logging.papyrus", "set", "On", "Tool"), ("logging.papyrus", "get", "-", "Tool")])
        self.assertEqual(len(traces), 1)
        plan[:] = ["page", "page", "-"] * 13
        self.assertEqual(len(run("mme_list_settings", "{}")), 13)
        self.assertEqual(len(traces), 1)

    def test_catalog_routes_share_the_public_api(self):
        from types import SimpleNamespace as NS
        from test_tentacle_tiers import translate

        # Exercise the catalog, support and job routes without calling the game.
        code = script("MMEMCMSettings").split('    ElseIf operation == "bug_report"', 1)[0] + "    EndIf\nEndFunction"
        code = code.replace("MMEAlertsMCM ", "").replace("MilkECON ", "").replace("String[] parts", "parts").replace(" as Int", "")
        jobs = []
        host = NS(QueueSettings=lambda *args: jobs.append(args) or "queued", SettingsResult=lambda ticket: ticket)
        env = dict(MMEExtensionsAPI=NS(GetToolCatalog=lambda: "catalog", RunTool=lambda name, args: (name, args)),
                   MMELog=NS(HasDiagnostics=lambda: True), MMEExtensionsNative=NS(DiagnosticStats=lambda: "snapshot"),
                   StringUtil=NS(Find=str.find),
                   MMEActions=NS(Host=lambda: host), MMESupport=NS(Dispatch=lambda *args: args),
                   MMEOriginalControls=NS(Page=lambda: "original controls"))
        exec(translate("Request", "settingKey,operation,value,origin", code), env)
        for origin in ("SkyLink", "SkyrimNet"):
            self.assertEqual(env["Request"]("-", "tool_catalog", "-", origin), "catalog")
            self.assertEqual(env["Request"]("mme_status", "run_tool", "{}", origin), ("mme_status", "{}"))

            self.assertEqual(env["Request"]("original", "page", "-", origin), "original controls")
            for operation in ("preview_group", "apply_group", "group_result"):
                self.assertEqual(env["Request"]("preset", operation, "1quiet", origin), "not_ready")
            for operation in ("inspect_support", "preview_maid", "adjust_maid", "recover_actor", "test_chest"):
                args = ("player", operation, "-")
                self.assertEqual(env["Request"](*args, origin), "invalid")
                self.assertEqual(env["Request"](*args, "Tool"), args)
        self.assertEqual(env["Request"]("-", "event_stats", "-", "Tool"), "snapshot")
        env["MMELog"].HasDiagnostics = lambda: False
        self.assertEqual(env["Request"]("-", "event_stats", "-", "Tool"), "needs_diagnostics")
        self.assertEqual(jobs, [])
        for operation in ("preview_group", "apply_group"):
            self.assertEqual(env["Request"]("preset", operation, "1quiet", "Tool"), "queued")
        self.assertEqual(jobs, [("preset", "1quiet", False), ("preset", "1quiet", True)])
        self.assertEqual(env["Request"]("G42", "group_result", "-", "Tool"), "G42")
        env["MMEActions"].Host = lambda: None
        self.assertEqual(env["Request"]("preset", "apply_group", "1quiet", "Tool"), "not_ready")

    def test_original_catalog_has_readers_writers_and_valid_preset_keys(self):
        controls = script("MMEOriginalControls")
        rows = re.findall(r'([a-zA-Z0-9_]+)~original~([^~"]+)~([^"|]+)', controls)
        keys = [key for key, default, label in rows]
        self.assertEqual(len(keys), 55)
        self.assertEqual(len(set(key.lower() for key in keys)), len(keys))
        for action in ("Read", "Apply"):
            body = controls.split("Function " + action + "(", 1)[1].split("EndFunction")[0]
            self.assertCountEqual(keys, re.findall(r'field == "([^"]+)"', body))
        presets = script("MMESettingsGroup").split("EndFunction")[0]
        used = re.findall(r'original[.]([a-zA-Z0-9_]+)=', presets)
        self.assertTrue(used)
        self.assertFalse(set(used) - set(keys))

    def test_report_uses_the_menu_export_once(self):
        from types import SimpleNamespace as NS
        from test_tentacle_tiers import translate

        for result, expected in [(None, "needs_diagnostics"), ("missing", "export_failed"), ("", "export_failed"), ("C:/report.log", "path=C:/report.log")]:
            calls = []
            env = dict(MMELog=NS(HasDiagnostics=lambda: result is not None, IsDiagnosticEnabled=lambda: False),
                       MMEExtensionsNative=NS(ExportPapyrusLog=lambda: calls.append("export") or result))
            exec(translate("ExportReport", "origin", script("MMEMCMSettings")), env)
            self.assertEqual(expected, env["ExportReport"]("SkyLink"))
            self.assertEqual(calls, ["export"] if result is not None else [])

    def test_trap_snapshot_handles_motion_and_cleanup(self):
        from types import SimpleNamespace as NS
        from test_tentacle_tiers import translate

        # Papyrus converts numbers to strings when appending to the report.
        actor = NS(GetFormID=lambda: "20")
        for prefix in ("", "fomod/choices/ostim-only"):
            source = (ROOT / prefix / "Source/Scripts/MMEDungeonSurprise.psc").read_text(encoding="utf-8-sig")
            env = dict(Subject=actor, Self=actor, GetFormID=lambda: "-2", Closing=False,
                       StoryPending="False", ReleaseConfirmed="True", Alarmed="False", Kind=1,
                       EscapeKey=17, Presses="3", LiveBlockReason=lambda: "ownership lost",
                       MMEState=NS(Label=str), StorageUtil=NS(GetFormValue=lambda *args: actor))
            exec(translate("TrapSnapshot", "", source), env)
            for index, stage in enumerate(("starting", "entering", "holding", "releasing", "recovery")):
                env["Phase"] = index
                report = env["TrapSnapshot"]()
                self.assertIn("stage=" + stage + "|creature=worm", report)
                self.assertEqual("|presses=3" in report, index == 2)
            self.assertIn("blockReason=ownership lost", report)
            env.update(Closing=True, Kind=2)
            self.assertIn("stage=cleanup|creature=mimic", env["TrapSnapshot"]())
            env["StorageUtil"].GetFormValue = lambda *args: None
            self.assertIn("stage=changed", env["TrapSnapshot"]())

    def test_armor_uses_the_wearers_actual_chest_and_lock(self):
        from types import SimpleNamespace as NS
        from test_tentacle_tiers import translate

        worn = NS(GetFormID=lambda: "-5", GetName=lambda: "Chest")
        lock = NS(GetFormID=lambda: "-3", GetName=lambda: "Other")
        actor = NS(GetFormID=lambda: "20", Is3DLoaded=lambda: True,
                   GetWornForm=lambda slot: worn if slot == 32 else None)
        state = NS(Unavailable=lambda a: "" if a else "missing_actor", Milk=lambda: True,
                   Role=lambda *args: "maid", Label=str)
        env = dict(MMEState=state, Armor=NS(GetMaskForSlot=lambda slot: slot),
                   MMETimedArmorLock=NS(IsLocked=lambda a: "True", GetDaysRemaining=lambda a: "1.5",
                                        GetLockedArmor=lambda a: lock),
                   MMEItemAttachments=NS(GetClassFast=lambda actor, item: 3),
                   MMEArmorScript=NS(ClassifyArmorQuiet=lambda milk, item, a: 3,
                                     GetDungeonStripBlockReason=lambda a, item: "protected" if item is worn else ""),
                   MMECustomArmorRegistry=NS(GetClassLabel=lambda value: "Parasite"))
        code = translate("ArmorStatus", "target", script("MMEGameInfo").replace("Armor item =", "item =").replace("Armor worn =", "worn ="))
        for expr in ("armorClass", "(armorClass > 0)", '(reason == "")'):
            code = code.replace("+ " + expr, "+ str(" + expr + ")")
        exec(code, env)
        report = env["ArmorStatus"]
        self.assertIn("missing_actor", report(None))
        data = report(actor)
        for field in ("chestArmorId=-5", "lockedArmorId=-3", "armorClass=3", "passesTrapStripCheck=False"):
            self.assertIn(field, data)
        actor.GetWornForm = lambda slot: None
        self.assertIn("status=empty", report(actor))
        actor.Is3DLoaded = lambda: False
        self.assertIn("status=unloaded", report(actor))

    def test_menu_and_game_use_the_same_settings(self):
        menu, core = script("MMEAlertsMCM"), script("MMEMCMSettings")
        self.assertIn('MMEFeedingChoice.SetMode(modes[index])', menu)
        self.assertIn('MMEFeedingChoice.SetModeFrom(value, origin)', core)
        self.assertIn('MMEMCMSettings.SaveNumber(True, (!MMELog.IsDiagnosticEnabled()) as Int, "MCM")', menu)
        self.assertIn('MMEMCMSettings.SaveNumber(False, value as Int, "MCM")', menu)
        self.assertIn('SetSliderOptionValueST(MMEMCMSettings.ChestChance()', menu)
        self.assertIn('SetSliderDialogInterval(5.0)', menu.split('State PoolChance')[1].split("EndState")[0])
        self.assertIn('number < 0 || number > 100 || number % 5 != 0', core)
        self.assertIn('value != (percent as String)', core)
        self.assertIn('"chestEventPoolChance", 10', script("MMEChestEventPool"))
        self.assertIn('"chestEventPoolChance", 10', core)
        self.assertIn('"' + '|'.join(map(str, range(0, 101, 5))) + '"', core)

    def test_master_toggle_is_saved_before_native_switch(self):
        from types import SimpleNamespace as NS
        from test_tentacle_tiers import translate

        state = {"live": False, "saves": 0, "fail": False}
        trace, sent = [], []

        def save(file, compact):
            state["saves"] += 1
            return not state["fail"]

        def publish(enabled, source):
            self.assertEqual(enabled, bool(state.get("enablePapyrusTrace", 0)))
            state["live"] = enabled
            sent.append((enabled, source))

        env = dict(
            JsonUtil=NS(HasIntValue=lambda file, key: key in state, SetIntValue=lambda file, key, value: state.update({key:value}),
                        GetIntValue=lambda file, key, fallback: state.get(key, fallback), Save=save,
                        UnsetIntValue=lambda file, key: state.pop(key)),
            MMELog=NS(HasDiagnostics=lambda:True, IsDiagnosticEnabled=lambda:state["live"], GetSettingsFile=lambda:"file",
                      Alarm=trace.append, MasterDiagnostic=trace.append),
            MMEExtensionsNative=NS(ReportMasterLoggingState=publish), SwitchText=lambda value: "On" if value else "Off")
        exec(translate("SaveNumber", "logging, number, origin", script("MMEMCMSettings").replace(" as String", "")), env)
        change = env["SaveNumber"]
        state["fail"] = True
        self.assertEqual(change(True, 1, "MCM"), "save_failed")
        self.assertNotIn("enablePapyrusTrace", state)
        self.assertFalse(state["live"])
        self.assertEqual(sent, [])
        state["fail"] = False
        self.assertEqual(change(True, 1, "MCM"), "On")
        self.assertEqual(change(True, 1, "MCM"), "On")
        state["live"] = False
        self.assertEqual(change(True, 1, "Tool"), "On")
        self.assertEqual(state["saves"], 2)
        self.assertEqual(change(True, 0, "Tool"), "Off")
        self.assertEqual(sent, [(True,"MCM"), (True,"Tool"), (False,"Tool")])
        self.assertEqual(len(trace), 1)
        self.assertIn("Save failed", trace[0])

    def test_save_failure_and_silent_reads(self):
        for name, unchanged, rollback in (
            ("MMEFeedingChoice", "If old == values[idx]", "UnsetStringValue"),
            ("MMEMCMSettings", "If previous != number", "UnsetIntValue"),
        ):
            owner = script(name)
            self.assertLess(owner.index(unchanged), owner.index("If !JsonUtil.Save"))
            failure, after = owner.split('If !JsonUtil.Save', 1)[1].split('Return "save_failed"', 1)
            self.assertIn(rollback, failure)
            self.assertNotIn('ReportMasterLoggingState', failure)
            self.assertLess(after.index("If MMELog.IsDiagnosticEnabled()"), after.index("[MME Settings]"))
        self.assertNotIn("MMELog.", script("MMESkyLinkMCM"))
        self.assertNotIn("MasterDiagnostic", script("MMEMCMSettings").split("String Function Request(")[1])


if __name__ == "__main__":
    unittest.main()
