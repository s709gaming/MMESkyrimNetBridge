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

    async def test_tools_check_readback_and_report_mismatches(self):
        request = AsyncMock(side_effect=["On", "OFF"])

        @asynccontextmanager
        async def connect(_):
            yield request

        server = menu.build_server(None)
        tools = await server.list_tools()
        self.assertEqual({t.name: t.annotations.readOnlyHint for t in tools}, {
            "mme_status": True, "mme_diagnostics": True, "mme_roster": True, "mme_actor_status": True,
            "mme_list_settings": True, "mme_get_setting": True, "mme_set_setting": False,
        })
        with patch.object(menu, "connect", connect), self.assertRaisesRegex(Exception, "different value"):
            await server.call_tool("mme_set_setting", {"key": "logging.papyrus", "value": "On"})
        self.assertEqual([c.args[1] for c in request.await_args_list], ["set", "get"])


if __name__ == "__main__":
    unittest.main()
