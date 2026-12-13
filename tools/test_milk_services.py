"""Run the trade and fitting rules without changing a game save."""
from pathlib import Path
from types import SimpleNamespace as NS
import math
import re
import unittest

from test_support_controls import environment, load, PapyrusArray
from test_mcm_settings import script
from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]


class Services(unittest.TestCase):
    def test_specialists_and_experienced_helpers(self):
        env = {}
        exec(translate("CanHelp", "request,kindId,smith,specialist,experienced", script("MMEVendorServices")), env)
        can = env["CanHelp"]
        for kind in (1, 2, 3, 4):
            self.assertEqual(can("fitting", kind, True, False, False), kind in (1, 4))
            self.assertEqual(can("fitting", kind, False, True, False), kind in (2, 3))
            self.assertFalse(can("fitting", kind, False, False, True))
        for action in ("unlock", "remove"):
            self.assertTrue(can(action, 0, False, False, True))
            self.assertFalse(can(action, 0, False, False, False))
        self.assertFalse(can("refit", 0, False, True, True))
        self.assertTrue(can("refit", 0, True, False, False))

    def test_dialogue_stays_in_character(self):
        for path in (ROOT/"SkyrimNetActions").glob("*.yaml"):
            body = path.read_text()
            description = re.search(r'^description: "(.+)"', body, re.M)[1]
            self.assertNotRegex(description, r"MME|OStim|Papyrus|MCP|API|inventory")
            if "BuyAllMilkFromPlayer" in body:
                for phrase in ("all", "means", "reason", "partial", "one payment"):
                    self.assertIn(phrase, body)
            if path.name.startswith(("mme_detach_", "mme_fit_")) and ("living" in path.name or "parasite" in path.name):
                self.assertIn("alchemist or mage", description)
            if "UnlockTimedArmor" in body:
                self.assertIn("Milk Maid", description)
                self.assertIn("Dwemer", description)
            if "customCategory:" in body:
                group = re.search(r"customCategory: (\w+)", body)[1]
                self.assertTrue((path.parent / (group + ".yaml")).exists())

    def test_public_api_uses_registered_actions(self):
        api = script("MMEExtensionsAPI")
        support = script("MMESupport")
        for name, routes in (("TradeMilk", {"milk_transaction"}),
                             ("ServiceArmor", {"service_armor"}),
                             ("ChangeMaid", {"preview_maid", "adjust_maid"})):
            body = api.split("Function " + name + "(")[1].split("EndFunction")[0]
            self.assertIn("MMESupport.Dispatch(", body)
            for route in routes:
                self.assertIn(f'"{route}"', body)
                self.assertIn(f'operation == "{route}"', support)
        for method, call in (("GetMaidSummary", "MMEState.ListMembers"),
                             ("GetMaidDetails", "MMEMaidDetails.Report"),
                             ("GetMilkMarket", '"milk_market"')):
            body = api.split("Function " + method + "(")[1].split("EndFunction")[0]
            self.assertIn(call, body)

    def test_sale_returns_before_the_player_answers(self):
        api = script("MMEExtensionsAPI").split("Function TradeMilk(")[1].split("EndFunction")[0]
        menu = script("MMEMCMSettings")
        host = script("MMEAlertsMCM")
        self.assertIn("seller.QueueMilkSale(False)", api)
        self.assertIn("seller.QueueMilkSale()", menu)
        self.assertIn("marketHost.LastMilkSale()", menu)
        self.assertIn("ModEvent.PushBool(handle, fromTool)", host)
        self.assertIn("OnMilkOffer(Int token, Bool fromTool)", host)
        self.assertNotIn("Trade(True)", script("MMEMilkTrade").split("Function Transaction(")[1].split("EndFunction")[0])

    def test_payment_and_fitting_names(self):
        env = environment()
        env["Math"] = NS(Floor=math.floor)
        load(env, "MMEMilkTrade", {"Payout": "gross,fees,multiplier"})
        load(env, "MMEVendorServices", {"Kind": "fitting"})
        self.assertEqual([env["Payout"](44, 0, n) for n in (10, 20, 40)], [22, 44, 88])
        self.assertEqual(env["Payout"](33, 2, 10), 15)
        self.assertEqual(env["Payout"](1, 2, 40), 0)
        self.assertEqual([env["Kind"](name) for name in ("milk","living","parasite","dwemer","all")], [1,2,3,4,0])

    def test_no_duplicate_bottles(self):
        code = script("MMEMilkTrade").replace("Form item =", "item =").replace("Form[] items =", "items =").replace(" as Potion", "")
        env = {}
        exec(translate("Collect", "kinds,held,stock,count", code), env)
        stock = PapyrusArray([None] * 4)
        held = PapyrusArray(["normal","special","jug","lactacid"])
        count = 0
        for choices in (["normal","absent"], ["normal","special"], ["special"]):
            count = env["Collect"](NS(ToArray=lambda: choices), held, stock, count)
        self.assertEqual(count, 2)
        self.assertEqual(stock[:2], ["normal","special"])

    def test_sale_rechecks_stock_and_price_before_payment(self):
        code = script("MMEMilkTrade")
        offer = code.split("String Function Offer(")[1]
        indices = [offer.index(text) for text in ("If !sell", "MilkTradeDialogue5.Show(payoutGold)",
            "Inventory(player, milk, current)", "player.GetItemCount(checkItem) != counts[i]",
            "checkPrice != gross", "player.RemoveItem", "economy.SellMilkDialogue", "purse + payoutGold")]
        self.assertEqual(indices, sorted(indices))
        self.assertEqual(offer.count("economy.SellMilkDialogue"), 1)
        self.assertNotIn("MilkTypeFormList", code)
        self.assertIn("FindFirstSupportedMilk(player, milk)", code)
        self.assertNotIn("FindFirstMilkForRecipient", code)
        self.assertNotIn("RegisterForUpdate", code)

    def test_all_actions_have_the_right_actor_and_callback(self):
        build = (ROOT/"build-package.ps1").read_text()
        controller = script("MMEAlertsController")
        count = 0
        for path in (ROOT/"SkyrimNetActions").glob("*.yaml"):
            body = path.read_text()
            name = re.search(r"^name: (\w+)", body)[1]
            if not name.startswith(("Detach","TakeOff","Fit","Unlock","BuyAll","Refit")):
                continue
            count += 1
            self.assertIn(path.name, build)
            self.assertIn("executionFunctionName: " + name, body)
            self.assertIn("type: speaker\n    name: vendor", body)
            ally = name.endswith("Ally")
            self.assertEqual("type: dynamic" in body, ally)
            args = "Actor vendor, Actor ally" if ally else "Actor vendor"
            callback = controller.split(f"Function {name}({args})")[1].split("EndFunction")[0]
            self.assertIn("Speak(vendor, ally," if ally else "Speak(vendor, Game.GetPlayer(),", callback)
            self.assertEqual(", True)" in callback, ally)
        self.assertEqual(count, 18)
        service = script("MMEVendorServices")
        self.assertIn("IsKnownAlly(who)", service)
        self.assertNotIn("RescueNearbyCompanions", service)
        self.assertIn("FitItem(who, armorClass, adding, vendor != None)", service)


if __name__ == "__main__":
    unittest.main()
