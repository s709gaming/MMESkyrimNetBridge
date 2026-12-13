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

    def test_worn_fittings_do_not_require_maid_status(self):
        milk = NS(MilkMaidFaction="maid", MilkSlaveFaction="slave")
        roles = set()
        player = NS(IsInFaction=lambda faction: faction in roles)
        env = dict(Skilled=lambda vendor,*args: vendor == "artisan",
                   StorageUtil=NS(GetIntValue=lambda *args: 0),
                   MMEDwemerArmor=NS(GetSequenceKey=lambda: "busy"))
        for name,args in [("CanUseFittings","wearer,milk"), ("FreeMaid","wearer,milk"),
                          ("Qualified","vendor,who,milk,armorClass")]:
            exec(translate(name,args,script("MMEVendorServices")),env)
        choices = []
        env.update(Game=NS(GetPlayer=lambda:player), Armor=NS(GetMaskForSlot=lambda slot:slot),
                   MMEVendorServices=NS(CanUseFittings=env["CanUseFittings"]),
                   MMETimedArmorLock=NS(IsLocked=lambda actor:locked),
                   MMEItemAttachments=NS(GetClassFast=lambda *args:0),
                   MMEArmorScript=NS(ClassifyOriginalArmorInternal=lambda *args:0),
                   MMECustomArmorRegistry=NS(ClassifyCustomArmor=lambda item:0),
                   Choices=lambda *args:choices.append(args[1:]))
        context = script("MMEArmorContext").replace("Armor worn =", "Actor worn =")
        exec(translate("Describe","target,milk,name,maid",context),env)
        for role in ("ordinary","maid","slave"):
            roles.clear()
            roles.add(role)
            for kind in range(1,5):
                self.assertEqual(env["Qualified"]("artisan",player,milk,kind), role != "slave")
                self.assertFalse(env["Qualified"]("stranger",player,milk,kind))
            self.assertEqual(env["FreeMaid"](player,milk), role == "maid")
            for garment,locked in [("coat",False),(None,False),("coat",True)]:
                player.GetWornForm = lambda slot: garment if slot == 32 else None
                env["Describe"](player,milk,"Player",role=="maid")
                allowed = bool(garment) and not locked and role != "slave"
                self.assertEqual(choices[-1],(allowed,False,False,False))
        for name in ("Blacksmith","DwemerBlacksmith","Mage","Alchemist"):
            self.assertIn("MMEVendorServices.CanUseFittings(playerActor, milkController)",
                          script("MME"+name+"Dialogue"))
        for path in (ROOT/"SkyrimNetActions").glob("mme_fit_*.yaml"):
            self.assertIn("dress first",path.read_text())
        self.assertIn("dress first",(ROOT/"SkyrimNetActions/mmearmor.yaml").read_text())

    def test_fitting_and_rewear_request_player_conversion_only(self):
        assigned = []
        player = NS(name="player", GetLeveledActorBase=lambda:NS(GetSex=lambda:1))
        ally = NS(name="ally", GetLeveledActorBase=player.GetLeveledActorBase)
        milk = NS(AssignSlotMaid=assigned.append)
        env = dict(Game=NS(GetPlayer=lambda:player), Quest=NS(GetQuest=lambda name:milk),
                   ClassifyCustomArmor=lambda *args:intrinsic,
                   MMEItemAttachments=NS(GetClass=lambda *args:kind),
                   MMEArmorScript=NS(ClassifyOriginalArmor=lambda *args:0,
                                     IsMMEMilkMaid=lambda actor,q: actor in assigned),
                   MMETimedArmorLock=NS(GetItemTag=lambda actor:""),
                   MMEExtensionsNative=NS(IsWornAttachmentFromTrap=lambda *args:trap))
        registry = script("MMECustomArmorRegistry")
        exec(translate("ClassifyForActor","wearer,item,diagnostic",registry),env)
        # Run the real equip path up to the first milk effect.
        source = registry.split("Function ApplyEquipEffects(",1)[1]
        source = "Function ApplyEquipEffects(" + source.split("    String armorName =",1)[0] + "EndFunction"
        exec(translate("ApplyEquipEffects","wearer,equippedArmor,showEquip",source.replace("ActorBase wearerBase", "Actor wearerBase")),env)
        equip = env["ApplyEquipEffects"]
        intrinsic = 0
        for kind in range(1,5):
            for rewear in (False,True):
                assigned.clear()
                trap = True
                equip(player,"coat",rewear)
                trap = False
                equip(ally,"coat",rewear)
                self.assertEqual(assigned,[])
                equip(player,"coat",rewear)
                equip(player,"coat",True)
                self.assertEqual(assigned,[player])
        assigned.clear()
        kind = 0
        equip(player,"plain coat",True)
        self.assertEqual(assigned,[])
        intrinsic = 2
        equip(player,"living suit",True)
        self.assertEqual(assigned,[player])

    def test_worn_fitting_and_armor_styles(self):
        env = {"StringUtil": NS(Find=lambda text, word: text.find(word))}
        for fn,args in [("Fitting","kind"),("Style","kind,label,suit"),("Color","label")]:
            exec(translate(fn,args,script("MMEArmorContext")),env)
        self.assertEqual([env["Fitting"](i) for i in range(6)], ["","milk","living","parasite","dwemer",""])
        for variant,color in [("Green Slime","green"),("Mashed Meat","crimson"),("Magma Misery","orange")]:
            for kind,label,style in [(2,"Living Armor","claws"),(3,"Tentacle Parasite","coils")]:
                name = "C5Kev's " + label + " Cuirass " + variant
                self.assertEqual(env["Style"](kind,name,False),style)
                self.assertIn(color,env["Color"](name))
        for name,style in [("Bikini","bikini"),("1-Pc","onepiece")]:
            self.assertEqual(env["Style"](2,"C5Kev's Herme Mora Cuirass "+name,False),style)
        self.assertEqual(env["Style"](4,"Other suit",False),"dwemer")
        self.assertEqual(env["Style"](4,"Dwarven Devious Cuirass",True),"suit")
        self.assertEqual(env["Color"]("Unknown"),"")

    def test_detach_is_separate_from_undressing(self):
        actions = ROOT / "SkyrimNetActions"
        self.assertEqual({p.stem for p in actions.glob("mme_detach*")},
                         {"mme_detach_fitting_from_player","mme_detach_fitting_from_ally"})
        service = script("MMEVendorServices")
        branch = service.split('If request == "detach"')[1].split('If result == ""')[0]
        for check in ["GetClass(who, previous)", "No separate fitting", 'request = "remove:" + fitting']:
            self.assertIn(check,branch)
        for forbidden in ["TakeOff(", "UnequipItem(", "ReleaseQuiet("]:
            self.assertNotIn(forbidden,branch)
        for role in ("player", "ally"):
            self.assertIn("leave them on", (actions/f"mme_detach_fitting_from_{role}.yaml").read_text())
            self.assertIn("entire outfit", (actions/f"mme_take_off_special_armor_for_{role}.yaml").read_text())

    def test_player_choices_match_the_worn_item(self):
        context = script("MMEArmorContext")
        for action, flag in [("fit_milk_to","CanFit"), ("fit_dwemer_to","CanFit"),
                             ("fit_living_to","CanFit"), ("fit_parasite_to","CanFit"),
                             ("take_off_special_armor_for","Special"), ("detach_fitting_from","CanDetach"),
                             ("refit","CanRefit"), ("unlock_timed_armor_for","Locked")]:
            filename = "mme_refit_player_milking_gear" if action == "refit" else "mme_" + action + "_player"
            yaml = (ROOT/"SkyrimNetActions"/(filename + ".yaml")).read_text()
            key = "MMEExtensions.TimedArmor.Locked" if flag == "Locked" else "MME.Prompt." + flag
            self.assertIn('["GetIntValue", "player", "' + key + '"]', yaml)
            self.assertIn(key, script("MMETimedArmorLock") if flag == "Locked" else context)
        self.assertIn("canService && added > 0",context)
        self.assertIn('tag != "" && StorageUtil.GetStringValue(target, "MMEExtensions.TimedArmor.ItemTag", "") == tag',context)
        service = script("MMEVendorServices").split("String Function CheckedRequest")[1].split("EndFunction")[0]
        release = service.index('MMETimedArmorLock.ReleaseQuiet(who, "Fitting removal")')
        for guard in ['!Qualified(vendor, who, milk', 'tag != "" && MMETimedArmorLock.IsLocked(who)',
                      '!Skilled(vendor, "unlock"', 'MMETimedArmorLock.GetLockedArmor(who) != item',
                      'MMETimedArmorLock.GetItemTag(who) != tag', 'MMEItemAttachments.Tag(who, item) != tag']:
            self.assertIn(guard,service[:release])
        self.assertIn('MMEItemAttachments.ServiceState',service[release:])
        self.assertIn('tag != MMEExtensionsNative.GetDwemerAttachmentTag(who, item)',script("MMEVendorServices"))

    def test_fitting_lock_only_releases_for_the_same_piece(self):
        source = script("MMEVendorServices")
        start = source.index('If tag != "" && MMETimedArmorLock.IsLocked(who)')
        guard = source[start:source.index("If MMEItemAttachments.ServiceState", start)]
        calls = []
        lock = NS(IsLocked=lambda a: True, GetLockedArmor=lambda a: "coat",
                  GetItemTag=lambda a: "7", ReleaseQuiet=lambda a,why: calls.append(a) or True)
        env = dict(MMETimedArmorLock=lock, MMEItemAttachments=NS(Tag=lambda a,i:"7"),
                   MMELog=NS(MasterDiagnostic=lambda s:None),
                   Skilled=lambda helper,*args:helper=="artisan", who="wearer", milk=True)
        block = "Function CheckLock()\n" + guard + "Return True\nEndFunction"
        exec(translate("CheckLock","vendor,adding,item,tag",block),env)
        check = env["CheckLock"]
        for args in [(None,False,"coat","7"),("artisan",True,"coat","7"),("untrained",False,"coat","7"),
                     ("artisan",False,"dress","7"),("artisan",False,"coat","6")]:
            self.assertIn("stage=blocked",check(*args))
        self.assertIs(check("artisan",False,"coat",""),True)  # No request to release a lock.
        self.assertEqual(calls,[])
        self.assertIs(check("artisan",False,"coat","7"),True)
        self.assertEqual(calls,["wearer"])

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
        self.assertEqual(count, 12)
        service = script("MMEVendorServices")
        self.assertIn("IsKnownAlly(who)", service)
        self.assertNotIn("RescueNearbyCompanions", service)
        self.assertIn("FitItem(who, armorClass, adding, vendor != None)", service)


if __name__ == "__main__":
    unittest.main()
