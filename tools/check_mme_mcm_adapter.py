"""Exercise the optional MCP tools offline with the developer SDK installed."""
import asyncio
import json
import unittest
from contextlib import asynccontextmanager
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch

import mme_mcm as menu


def result(**fields):
    return SimpleNamespace(isError=False, content=[SimpleNamespace(type="text", text=json.dumps(fields))])


class AdapterTests(unittest.IsolatedAsyncioTestCase):
    async def test_help_is_visible_to_a_new_client(self):
        tools = await menu.build_server(None).list_tools()
        help_text = {}
        for tool in tools:
            self.assertTrue(tool.description.strip(), tool.name)
            inputs = tool.inputSchema["properties"]
            for name, info in inputs.items():
                self.assertTrue(info.get("description", "").strip(), (tool.name, name))
            help_text[tool.name] = " ".join([tool.description, *(i["description"] for i in inputs.values())])
        for tool, words in {
            "mme_preview_change": ("milk", "percent", "soreness", "1 recovered"),
            "mme_adjust_maid": ("mme_preview_change", "base", "scale", "generation"),
            "mme_recover": ("unlock", "armor", "lose milk", "Milk Chorus", "mme_armor_status"),
            "mme_mcm": ("batch", "key=value", "restore", "undo", "ticket", "slot", "other saves"),
            "mme_regression": ("disposable", "Dev Quick Start"),
        }.items():
            for word in words:
                self.assertIn(word, help_text[tool], tool)

    def test_reference_and_escaped_names(self):
        for ref in ["FF00086E", "FE001900", "00000014"]:
            self.assertEqual(menu.hex_id(menu.reference(ref)), ref)
        for bad in ["00000000", "1", "Lydia", "0123456789", "-1"]:
            with self.assertRaises(ValueError):
                menu.reference(bad)
        record = menu.fields("id=20|name=Test = 1|milk=-1.0000|level=0|loaded=TRUE")
        self.assertEqual(record, dict(id="00000014", name="Test = 1", milk=None, level=0, loaded=True))

    def test_missing_data_and_stale_cache(self):
        report = menu.actor_report('state=maid|milk=3|capacity=4|productionPercent=100|cached={"valid":true,"current":1,"maximum":4}')
        self.assertIn("differs", report["clues"][0])
        self.assertEqual(menu.actor_report("state=dead"), {"state": "dead", "clues": []})
        self.assertIn("unavailable", menu.health({"quest": "missing"})["checks"][0])

    def test_page_permissions(self):
        rows = menu.page_entries("body", "sound~switch~1~Sound|amount~float~1.5~Speed")
        self.assertTrue(rows[0]["writable"])
        self.assertFalse(rows[1]["writable"])
        self.assertFalse(menu.unpack("body.amount", "float|1.5|1.5|Speed|read_only")["writable"])

    async def test_support_calls_the_same_dispatcher(self):
        request = AsyncMock(return_value='{"stage":"blocked"}')

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            server = menu.build_server(None)
            await server.call_tool("mme_adjust_maid", dict(actor="player", field="pain", value="0", confirm=False))
            self.assertEqual(request.call_args.args[0:2], ("mme_adjust_maid", "run_tool"))
            self.assertIn('"confirm":false', request.call_args.args[2])
            await server.call_tool("mme_settings_preview", dict(mode="undo"))
            self.assertNotIn("items", request.call_args.args[2])
        data = menu.unpack("original.MilkGenValue", "original|0.075000|0.06|Growth|range|0.003|0.30|0.003|factor")
        self.assertEqual((data["step"], data["current"]), (0.003, "0.075"))

    def test_live_rules_and_units(self):
        data = menu.unpack("general.Production", "original|100.000000|100|Production|range|0|200|10|%")
        self.assertEqual((data["minimum"], data["maximum"], data["step"], data["unit"]), (0, 200, 10, "%"))
        self.assertEqual(data["scope"], "current save")
        for field in ("followerControls", "essentialFollowers"):
            setting = menu.unpack("general." + field, "switch|Off|On|Followers|Off|On")
            self.assertEqual(setting["scope"], "current save")
            self.assertTrue(setting["writable"])
        info = menu.unpack("body.enableMilkLeaks", "switch|Off|On|Leaks|needs_leaks")
        self.assertFalse(info["writable"])
        self.assertIn("Oninus", info["reason"])

    async def test_numbers_round_trip_and_bad_steps_do_not_retry(self):
        request = AsyncMock(side_effect=["20", "20.000000"])
        result = await menu.save(request, "body.pollingInterval", "20.00")
        self.assertEqual(result["current"], "20")
        self.assertEqual(request.await_args_list[0].args[-1], "20")
        request = AsyncMock(side_effect=[ValueError(menu.ERRORS["invalid"]),
                                        "original|100.000000|100|Production|range|0|200|10|%"])
        with self.assertRaisesRegex(ValueError, "steps of 10"):
            await menu.save(request, "general.Production", "47")
        self.assertEqual([c.args[1] for c in request.await_args_list], ["set", "describe"])
        with self.assertRaises(ValueError):
            await menu.save(request, "general.Production|bad", "50")
        self.assertEqual(request.await_count, 2)

    async def test_search_filters_before_checking_optional_switches(self):
        request = AsyncMock(side_effect=[
            "logging.papyrus", "toggle|Off|Off|Papyrus Logging|Off|On", "body",
            "enableMilkLeaks~switch~1~Milk Leaks|enableMilkFullnessIdles~switch~1~Milk Idles",
            "switch|On|On|Milk Leaks|needs_leaks",
        ])

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            _, answer = await menu.build_server(None).call_tool("mme_list_settings", {"search": "leaks milk"})
        result, = answer["result"]
        self.assertEqual(result["key"], "body.enableMilkLeaks")
        self.assertFalse(result["writable"])
        self.assertIn("patch", result["reason"])
        self.assertEqual(request.await_count, 5)

    async def test_fullness_idles_can_be_disabled_without_an_addon_check(self):
        key = "body.enableMilkFullnessIdles"
        request = AsyncMock(side_effect=["enableMilkFullnessIdles~switch~1~Milk Fullness Idles", "Off", "Off"])

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            server = menu.build_server(None)
            _, listing = await server.call_tool("mme_list_settings", {"page": "body"})
            row, = listing["result"]
            self.assertEqual(row["key"], key)
            self.assertTrue(row["writable"])
            _, saved = await server.call_tool("mme_set_setting", {"key": key, "value": "Off"})
            self.assertTrue(saved["verified"])
            self.assertEqual(saved["current"], "Off")
        self.assertEqual([c.args[1] for c in request.await_args_list], ["page", "set", "get"])

    async def test_scene_diagnostics_is_one_read(self):
        ticket = "S101.1000001.-2.20.OStim.Shadowman"
        request = AsyncMock(return_value="stage=ready|requestId=" + ticket +
                            "|assets=missing|missingFiles=A.hkx,B.hkx|masterReferences=not_found")

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            _, result = await menu.build_server(None).call_tool("mme_scene_diagnostics", dict(request_id=ticket))
        request.assert_awaited_once_with(ticket, "scene_diagnostics")
        self.assertEqual(result["missingFiles"], ["A.hkx", "B.hkx"])
        self.assertEqual(len(result["warnings"]), 2)

    def test_completion_never_proves_playback(self):
        base = "|requestId=s1.1.20.21.SexLab.Original|preference=original|animation=Shadowman"
        both = "|sourceNode=Matched|drinkerNode=MATCHED"
        done = menu.scene_result("stage=completed" + base + both + "|milkBefore=3|milkNow=0")
        self.assertEqual(done["sourceMilkChange"], -3)
        self.assertEqual(done["playback"], "unverified")
        self.assertIn("selected Shadowman", done["warnings"][0])
        self.assertEqual(menu.scene_result("stage=started" + base + both)["playback"], "both_clips_observed")
        partial = menu.scene_result("stage=started" + base + "|sourceNode=matched|drinkerNode=not_seen")
        self.assertEqual(partial["playback"], "unverified")
        self.assertEqual(len(partial["warnings"]), 2)
        waiting = menu.scene_result("stage=accepted|requestId=test|waitingSeconds=12|milkBefore=-1|milkNow=1")
        self.assertIn("waiting", waiting["warnings"][0])
        self.assertNotIn("sourceMilkChange", waiting)
        self.assertIn("warnings", menu.scene_result("stage=aborted|requestId=test|cancelRequested=False"))
        self.assertNotIn("warnings", menu.scene_result("stage=aborted|requestId=test|cancelRequested=True"))

    def test_scene_receipts_must_match(self):
        ticket = "S101.1000001.-2.20.OStim.Random"
        for text in ("stage=started", "stage=completed|requestId=other"):
            with self.assertRaises(RuntimeError):
                menu.scene_result(text, ticket)
        self.assertEqual(menu.scene_result("stage=unknown", ticket), {"stage": "unknown"})

    async def test_scene_pair_status_cancel_and_regression(self):
        ticket = "S101.1000001.-2.20.OStim.Random"
        receipt = "|requestId=" + ticket + "|sourceId=-2|drinkerId=20"
        request = AsyncMock(side_effect=[
            "stage=ready" + receipt + "|available=original,shadowman",
            "stage=accepted" + receipt + "|animation=",
            "stage=started" + receipt + "|animation=Shadowman",
            "stage=aborted" + receipt + "|cancelRequested=True",
            "stage=blocked|reason=Dev Quick Start is required",
            "Regression tests: 138 passed, 0 failed.",
            "Regression tests: 137 passed, 1 failed.",
            "Regression tests: 0 passed, 0 failed.",
        ])

        @asynccontextmanager
        async def connect(_):
            yield request

        server = menu.build_server(None)
        with patch.object(menu, "connect", connect):
            _, ready = await server.call_tool("mme_scene_check", dict(source="FFFFFFFE", drinker="player"))
            request.assert_awaited_with("-2", "scene_check", "player")
            self.assertEqual(ready["available"], ["Original", "Shadowman"])
            self.assertEqual((ready["sourceId"], ready["drinkerId"]), ("FFFFFFFE", "00000014"))
            for operation, stage in (("start", "accepted"), ("status", "started"), ("cancel", "aborted")):
                _, result = await server.call_tool("mme_scene_" + operation, dict(request_id=ticket))
                self.assertEqual(result["stage"], stage)
                request.assert_awaited_with(ticket, "scene_" + operation)
            for stage in ("blocked", "passed", "failed"):
                _, report = await server.call_tool("mme_regression", {})
                self.assertEqual(report["stage"], stage)
            self.assertEqual(report["failed"], 1)
            with self.assertRaisesRegex(Exception, "No valid regression"):
                await server.call_tool("mme_regression", {})
            for bad in ("", "1", "r1.1.20.self_milk", ticket + "|get", ticket.replace("OStim", "PPlus")):
                with self.assertRaises(Exception):
                    await server.call_tool("mme_scene_start", dict(request_id=bad))
            self.assertEqual(request.await_count, 8)

    async def test_action_receipts_and_signed_actors(self):
        ticket = "R101.1.-2.create_maid"
        request = AsyncMock(side_effect=["stage=ready|requestId=" + ticket, "stage=queued|requestId=" + ticket,
                                         "stage=declined|id=-2", "inventory=ready|itemId=20|temporary=TRUE"])

        @asynccontextmanager
        async def connect(_):
            yield request

        server = menu.build_server(None)
        actor = "FFFFFFFE"
        args = dict(actor=actor, action="create_maid")
        with patch.object(menu, "connect", connect):
            _, check = await server.call_tool("mme_check_action", args)
            self.assertEqual(check["requestId"], ticket)
            _, result = await server.call_tool("mme_request_action", dict(**args, request_id=ticket))
            self.assertEqual(result["stage"], "queued")
            _, result = await server.call_tool("mme_actor_status", dict(actor=actor, request_id=ticket))
            self.assertEqual(result, {"stage": "declined", "id": actor})
            _, result = await server.call_tool("mme_actor_status", dict(actor=actor, detail="inventory"))
            self.assertEqual(result["itemId"], "00000014")
            self.assertTrue(result["temporary"])
            with self.assertRaises(Exception):
                await server.call_tool("mme_request_action", dict(**args, request_id="garbage"))
            with self.assertRaises(Exception):
                await server.call_tool("mme_request_action", dict(actor=actor, action="force", request_id=ticket))
        self.assertEqual([c.args for c in request.await_args_list], [
            ("-2", "action_check", "create_maid"), ("-2", "create_maid", ticket),
            ("-2", "action_result", ticket), ("-2", "inventory", "-2")])

    async def test_late_action_reply_never_resends(self):
        session = AsyncMock()
        session.call_tool.side_effect = [
            result(success=True), *[result(value="4|old") for _ in range(5)],
            result(value="12|stage=queued"),
        ]
        with patch.object(menu.secrets, "randbelow", return_value=11), patch.object(asyncio, "sleep", new_callable=AsyncMock):
            answer = await menu.skyrimnet(session, "player", "self_milk", "r5.1.20.self_milk")
        self.assertEqual(answer, "stage=queued")
        names = [call.args[0] for call in session.call_tool.await_args_list]
        self.assertEqual(names.count("execute_quest_function"), 1)
        self.assertEqual(names.count("get_quest_property_value"), 6)

    async def test_skylink_uses_strings(self):
        session = AsyncMock()
        session.call_tool.return_value = result(result="Off")
        self.assertEqual(await menu.skylink(session, "logging.papyrus", "get", "-"), "Off")
        _, args = session.call_tool.await_args.args
        self.assertEqual(json.loads(args["args"]), ["logging.papyrus", "get", "-"])

    async def test_skyrimnet_waits_for_its_own_answer(self):
        session = AsyncMock()
        session.call_tool.side_effect = [
            result(success=True, executionResult=0),
            result(success=True, value="11|Random"),
            result(success=True, value="12|Off|On"),
        ]
        with patch.object(menu.secrets, "randbelow", return_value=11):
            value = await menu.skyrimnet(session, "logging.papyrus", "choices", "-")
        self.assertEqual(value, "Off|On")

    async def test_missing_reply_never_repeats_a_write(self):
        session = AsyncMock()
        session.call_tool.return_value = result(success=True, value="0|On")
        with patch.object(asyncio, "sleep", new_callable=AsyncMock), self.assertRaises(TimeoutError):
            await menu.skyrimnet(session, "logging.papyrus", "set", "On")
        names = [c.args[0] for c in session.call_tool.await_args_list]
        self.assertEqual(names.count("execute_quest_function"), 1)
        self.assertEqual(names.count("get_quest_property_value"), 5)

    async def test_report_never_retries_or_claims_a_failed_export(self):
        path = r"C:\Users\Example\Reports\MME-Papyrus-Report.log"
        request = AsyncMock(side_effect=["missing", "export_failed", "path=" + path, "path=", TimeoutError()])

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            server = menu.build_server(None)
            for reason in ("Papyrus logging", "SKSE"):
                _, report = await server.call_tool("mme_bug_report", {})
                self.assertFalse(report["saved"])
                self.assertIn(reason, report["reason"])
            _, report = await server.call_tool("mme_bug_report", {})
            self.assertEqual(report, dict(saved=True, path=path))
            for message in ("No report path", "Export unconfirmed"):
                with self.assertRaisesRegex(Exception, message):
                    await server.call_tool("mme_bug_report", {})
        self.assertEqual(request.await_count, 5)
        for call in request.await_args_list:
            self.assertEqual(call.args, ("-", "bug_report", "export"))

    async def test_vendor_self_fitting(self):
        request = AsyncMock(return_value="vendorEligible=true|vendorAction=Add|vendorFitting=Milk")

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            server = menu.build_server(None)
            _, info = await server.call_tool("mme_armor_status", {"actor":"0001A67C", "vendor":"0001A67C"})
            request.assert_awaited_once_with("108156", "armor_status", "108156")
            self.assertIs(info["vendorEligible"], True)
            self.assertEqual((info["vendorAction"], info["vendorFitting"]), ("add", "milk"))
            with self.assertRaisesRegex(Exception, "NPC reference"):
                await server.call_tool("mme_armor_status", {"vendor":"player"})

    async def test_trap_and_armor_snapshots(self):
        request = AsyncMock(side_effect=[
            "stage=idle", "stage=holding|trapId=-2|id=20|creature=worm|releaseConfirmed=False|presses=5",
            "status=worn|id=-2|chestArmor=007|chestArmorId=123|armorLocked=True|lockDays=1.5|passesTrapStripCheck=False|stripBlockReason=protected keyword=NoStrip",
            "status=unavailable|reason=dead",
        ])

        @asynccontextmanager
        async def connect(_):
            yield request

        with patch.object(menu, "connect", connect):
            server = menu.build_server(None)
            _, idle = await server.call_tool("mme_trap_status", {})
            self.assertEqual(idle, {"stage": "idle"})
            _, trap = await server.call_tool("mme_trap_status", {})
            request.assert_awaited_with("-", "trap_status")
            self.assertEqual((trap["trapId"], trap["id"], trap["presses"]), ("FFFFFFFE", "00000014", 5))
            self.assertIs(trap["releaseConfirmed"], False)
            _, worn = await server.call_tool("mme_armor_status", {"actor": "FFFFFFFE"})
            request.assert_awaited_with("-2", "armor_status")
            self.assertEqual(worn["chestArmor"], "007")
            self.assertEqual(worn["stripBlockReason"], "protected keyword=NoStrip")
            self.assertIs(worn["passesTrapStripCheck"], False)
            self.assertEqual(worn["lockDays"], 1.5)
            _, dead = await server.call_tool("mme_armor_status", {})
            request.assert_awaited_with("player", "armor_status")
            self.assertEqual(dead["reason"], "dead")
            with self.assertRaisesRegex(Exception, "reference ID"):
                await server.call_tool("mme_armor_status", {"actor": "00000000"})
            self.assertEqual(request.await_count, 4)

    async def test_event_window_is_bounded_and_never_exports(self):
        from tempfile import TemporaryDirectory
        request = AsyncMock(return_value="Off")

        @asynccontextmanager
        async def connect(_):
            yield request

        with TemporaryDirectory() as d, patch.object(menu, "connect", connect):
            path = menu.Path(d) / "Papyrus.0.log"
            self.assertEqual(menu.event_summary(path, True)["status"], "missing")
            path.write_bytes(b"")
            self.assertEqual(menu.event_summary(path, True)["status"], "no_mme_lines")
            trap = "[12/12/2026 - 04:17:53PM] [MME Dungeon Trap] actor=Private | "
            armor = "[12/12/2026 - 04:17:53PM] [MME Extensions Armor] detected | actor=Private\n"
            frame = "\t[MME_Quest (12345678)].MMEAlertsController.OnArmorEquipped() - line 50\n"
            path.write_text(armor + "x" * 1048576 + "\n" + armor * 2 + frame * 3 +
                            trap + "entry accepted | kind=1\n" +
                            trap + "kind=1 | failure=animation phase timeout | phase=3\n" +
                            trap + "cleanup | completed=False | confirmed release=TRUE\n")
            with patch.object(menu, "papyrus_log", return_value=path):
                _, report = await menu.build_server(None).call_tool("mme_event_stats", {})
            request.assert_awaited_once_with("logging.papyrus", "get")
            self.assertTrue(report["truncated"])
            self.assertFalse(report["loggingNow"])
            self.assertEqual(report["loggedStackFrames"], {"mmealertscontroller.onarmorequipped": 3})
            self.assertEqual(report["armorDetections"], 2)
            self.assertEqual(report["peakArmorDetectionsInOneSecond"], 2)
            self.assertEqual(report["phaseTimeouts"], 1)
            self.assertEqual(report["confirmedReleases"], 1)
            self.assertNotIn("Private", str(report))

    async def test_tools_check_readback_and_report_mismatches(self):
        request = AsyncMock(side_effect=["On", "OFF"])

        @asynccontextmanager
        async def connect(_):
            yield request

        server = menu.build_server(None)
        tools = await server.list_tools()
        self.assertEqual({t.name: t.annotations.readOnlyHint for t in tools}, {
            "mme_troubleshoot": True,
            "mme_compare_actors": True,
            "mme_preview_change": True,
            "mme_adjust_maid": False,
            "mme_follower_status": True, "mme_follower": False, "mme_start_leak": False, "mme_leak_status": True, "mme_leak_trigger": False,
            "mme_milk_craze": True, "mme_set_milk_craze": False, "mme_milk_market": True, "mme_milk_transaction": False,
            "mme_armor_conversion": False, "mme_armor_service": False,
            "mme_recover": False,
            "mme_chest": False,
            "mme_mcm": False,
            "mme_bug_report": False, "mme_event_stats": True, "mme_armor_status": True, "mme_trap_status": True,
            "mme_status": True, "mme_diagnostics": True, "mme_roster": True, "mme_actor_status": True,
            "mme_check_action": True, "mme_request_action": False,
            "mme_scene_check": True, "mme_scene_start": False, "mme_scene_status": True,
            "mme_scene_cancel": False, "mme_scene_diagnostics": True, "mme_regression": False,
        })
        with patch.object(menu, "connect", connect), self.assertRaisesRegex(Exception, "different value"):
            await server.call_tool("mme_set_setting", {"key": "logging.papyrus", "value": "On"})
        self.assertEqual([c.args[1] for c in request.await_args_list], ["set", "get"])


if __name__ == "__main__":
    unittest.main()
