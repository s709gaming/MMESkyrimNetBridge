"""Run the trade and fitting rules without changing a game save."""
from pathlib import Path
from types import SimpleNamespace as NS
import ast
import math
import re
import unittest

from test_support_controls import environment, load, PapyrusArray, StringAddition, add
from test_mcm_settings import script
from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]


class Services(unittest.TestCase):
    def test_armor_question_matches_the_service(self):
        player,ally,vendor="Player","Lydia","Adrianne"
        env=dict(add=add, Game=NS(GetPlayer=lambda:player), MMELocalization=NS(Text=lambda text:text),
                 MMEForcedMilkDrink=NS(GetActorName=str),
                 MMEArmorNotices=NS(Owner=lambda who:"your" if who==player else who+"'s"),
                 MMENarrationText=NS(Render=lambda line,k,v,k2,v2:line.format(**{k:v,k2:v2})),
                 StringUtil=NS(Find=lambda s,t:s.find(t)), CanBecomeMaid=lambda _:True)
        load(env,"MMEArmorConfirmation",dict(Question="request",Prompt="vendor,who,request,locked"))
        prompt=env["Prompt"]
        for kind in ("milk","dwemer","living","parasite"):
            self.assertNotIn("Milk Maid", prompt(vendor,player,"add:"+kind,False))
            line=prompt(vendor,ally,"add:"+kind,False)
            self.assertIn("Lydia's",line)
            self.assertNotIn("Milk Maid",line)
            self.assertNotIn("releases the lock",prompt(vendor,player,"remove:"+kind,True))
        env["CanBecomeMaid"]=lambda _:False
        self.assertNotIn("Milk Maid",prompt(vendor,player,"add:milk",False))
        self.assertIn("breathing room",prompt(vendor,player,"refit",False))
        self.assertEqual(prompt(vendor,player,"sell_all",False),"")
        self.assertIn("releases the lock",prompt(vendor,ally,"remove",True))
        self.assertNotIn("releases the lock",prompt(vendor,player,"unlock",True))

    def test_only_yes_keeps_the_armor_offer_open_for_commit(self):
        released, alarms = [], []
        def read(ticket, finish):
            if finish:
                released.append(ticket)
                return 0
            return next(answers,0)
        env=dict(add=add, Prompt=lambda *_:"Confirm?", MMELocalization=NS(Text=str),
                 MMEExtensionsNative=NS(AskArmorService=lambda *_:issued,ArmorServiceAnswer=read),
                 UI=NS(IsMenuOpen=lambda menu:False), Utility=NS(WaitMenuMode=lambda _:None),
                 MMELog=NS(MasterDiagnostic=lambda _:None), Failed=lambda *args:alarms.append(args))
        load(env,"MMEArmorConfirmation",dict(Ask="vendor,who,item,request,locked",Valid="ticket"))
        for issued,answer,expected in [(0,0,0),(-1,0,-1),(73,1,73),(73,2,-2),
                                       (73,3,-3),(73,4,-3),(73,0,-3)]:
            with self.subTest(issued=issued,answer=answer):
                answers=iter([0,answer,answer])
                released.clear()
                alarms.clear()
                value=env["Ask"]("Arcadia","Player","coat","add:living",False)
                self.assertEqual(value,expected)
                self.assertEqual(released,[73] if issued>0 and answer!=1 else [])
                self.assertEqual(bool(alarms),issued<0 or (issued>0 and answer in (0,4)))
                if value>0:
                    self.assertTrue(env["Valid"](value))
                    self.assertFalse(env["Valid"](value))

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

    def test_vendor_fittings_require_registered_maid(self):
        milk = NS(MilkMaidFaction="maid", MilkSlaveFaction="slave")
        roles = set()
        player = NS(IsInFaction=lambda faction: faction in roles)
        env = dict(MMEState=NS(Role=lambda *_:role),Skilled=lambda vendor,*args: vendor == "artisan",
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
                self.assertEqual(env["Qualified"]("artisan",player,milk,kind), role == "maid")
                self.assertFalse(env["Qualified"]("stranger",player,milk,kind))
            self.assertEqual(env["FreeMaid"](player,milk), role == "maid")
            for garment,locked in [("coat",False),(None,False),("coat",True)]:
                player.GetWornForm = lambda slot: garment if slot == 32 else None
                env["Describe"](player,milk,"Player",role=="maid")
                allowed = bool(garment) and not locked and role == "maid"
                self.assertEqual(choices[-1],(allowed,False,False,False))
        for name in ("Blacksmith","DwemerBlacksmith","Mage","Alchemist"):
            self.assertIn("MMEVendorServices.CanUseFittings(playerActor, milkController)",
                          script("MME"+name+"Dialogue"))
        for path in (ROOT/"SkyrimNet/actions").glob("mme_fit_*.yaml"):
            self.assertIn("is wearing",path.read_text())
        self.assertIn("needs clothes or body armor", script("MMEArmorContext"))

    def test_ally_actions_from_speaker_to_verified_result(self):
        def person(name):
            return NS(name=name, GetFormID=lambda:53, GetWornForm=lambda slot:coat if slot==32 else None,
                      IsInFaction=lambda faction:faction=="maid" and name=="Lydia")
        player, vendor, ally = map(person, ("Player", "Adrianne", "Lydia"))
        actors = [player, vendor, ally]
        coat, locked, friendly, available = "coat", False, True, True
        notices, events, writes, traces = [], [], [], []
        def fit(who, item, kind, adding, story):
            writes.append((who,item,kind,adding,story))
            return True
        milk = NS(IsRunning=lambda:True, MilkSlaveFaction="slave", MilkMaidFaction="maid")
        env = dict(add=add, Game=NS(GetPlayer=lambda:player), MMEState=NS(Milk=lambda:milk,Role=lambda *_:"maid"),
            MMEVendorRecipients=NS(Eligible=lambda who,*_:who==ally and available),
            MMEAlertsController=NS(IsExtensionsEnabled=lambda:True,IsDhlpSuspended=lambda:False),
            MMEExtensionsNative=NS(GetNearbyServiceActors=lambda radius:actors,ArmorServiceAnswer=lambda *_:1),
            MMEArmorConfirmation=NS(Ask=lambda *_:42, Valid=lambda ticket:ticket==42),
            MMEAlertsSkyrimNet=NS(ResolveActorName=lambda actor,fallback:actor.name,
                                  ShareService=lambda *args:events.append(args)),
            MMEArmorNotices=NS(Done=lambda *args:notices.append(args),Blocked=lambda why:None),
            MMELog=NS(MasterDiagnostic=traces.append), MMEOriginalSettings=NS(Failure=lambda *args:None),
            Nearby=lambda actor:actor!=ally or available,
            MMEFollowerArmorRescue=NS(IsKnownAlly=lambda a:friendly,IsNearbyAlly=lambda a,v:friendly),
            MMEAnimationSafety=NS(GetStartBlockReason=lambda *a:""),
            Armor=NS(GetMaskForSlot=lambda n:n), MMETimedArmorLock=NS(IsLocked=lambda a:locked),
            StringUtil=NS(Split=lambda t,d:t.split(d),Find=lambda t,pat:t.find(pat)),
            MMEItemAttachments=NS(ServiceState=lambda a,k:3 if locked else 1,FitWornItem=fit,
                GetClassFast=lambda *a:0,GetClass=lambda a,i:writes[-1][2] if confirmed else 0),
            StorageUtil=NS(GetIntValue=lambda *a:0),MMEDwemerArmor=NS(GetSequenceKey=lambda:"busy"))
        load(env,"MMEVendorServices",dict(Kind="fitting",CanUseFittings="wearer,milk",
             Qualified="vendor,who,milk,armorClass",CheckedRequest="who,request,vendor,previous,tag,ticket=-1",
             HasUniqueNearbyName="wearer",Setback="result",Speak="vendor,who,request,ally=False",
             CanHelp="request,kindId,smith,specialist,experienced"))
        env["Skilled"] = lambda v,r,k,m:env["CanHelp"](r,k,smith,not smith,False)
        env["MMEVendorServices"] = NS(**env)
        load(env,"MMEArmorContext",dict(AllyOutfit="target,milk,name,worn"))
        def describe():
            return env["AllyOutfit"](ally,milk,ally.name,coat)
        self.assertIn("room for a fitting",describe())
        # A refusal, busy prompt or changed garment must leave the ally untouched.
        confirmed = True
        smith = True
        for request in ("add:milk", "remove:milk"):
            self.assertIn("registered Milk Maid", env["CheckedRequest"](player, request, None, None, ""))
        for answer in (-2, 0, -3):
            env["MMEArmorConfirmation"].Ask=lambda *_:answer
            self.assertEqual(env["Speak"](vendor,ally,"add:milk",True),"stage=cancelled")
            self.assertFalse(writes or notices)
        self.assertEqual([e[2] for e in events],["declined","cancelled"])
        events.clear()
        def change_coat(*_):
            nonlocal coat
            coat = "another coat"
            return 42
        env["MMEArmorConfirmation"].Ask=change_coat
        env["Speak"](vendor,ally,"add:milk",True)
        self.assertFalse(writes or notices)
        coat="coat"
        events.clear()
        env["MMEArmorConfirmation"].Ask=lambda *_:42
        for number,kind in enumerate(("milk","living","parasite","dwemer"),1):
            path = ROOT/"SkyrimNet/actions"/f"mme_fit_{kind}_to_ally.yaml"
            body = path.read_text()
            self.assertIn("named ally",body)
            self.assertIn("Exact name of the nearby adult ally",body)
            self.assertNotIn("MME.Prompt.CanFit",body)
            action = re.search(r"executionFunctionName: (\w+)",body)[1]
            load(env,"MMEAlertsController",{action:"vendor,ally"})
            smith = number in (1,4)
            env[action](vendor,ally)
            self.assertEqual(writes,[(ally,"coat",number,True,True)])
            self.assertEqual(notices,[(vendor,ally,"add:"+kind)])
            self.assertEqual(events,notices)
            writes.clear()
            notices.clear()
            events.clear()
            smith = not smith
            env[action](vendor,ally)
            self.assertFalse(writes or notices)
            events.clear()
        smith = True
        call = env["FitMilkToAlly"]
        for target in (None, player, vendor, person("Away")):
            call(vendor,target)
        actors.append(person("Lydia"))
        call(vendor,ally)
        self.assertEqual(events[-1],(vendor,ally,"unclear_wearer"))
        actors.pop()
        ally.name = ""
        call(vendor,ally)
        ally.name = "Lydia"
        coat = None
        self.assertIn("needs clothes",describe())
        call(vendor,ally)
        self.assertEqual(events[-1],(vendor,ally,"needs_clothes"))
        coat = "coat"
        friendly = False
        self.assertIn("room for a fitting", describe())
        for available,locked in ((False,False),(True,True)):
            self.assertEqual("",describe())
            call(vendor,ally)
        self.assertFalse(writes or notices)
        self.assertTrue(any("clearly named" in line for line in traces))
        locked = confirmed = False
        call(vendor,ally)
        self.assertEqual(len(writes),1)
        self.assertFalse(notices)
        self.assertEqual(events[-1],(vendor,ally,"blocked"))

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
        actions = ROOT / "SkyrimNet/actions"
        self.assertEqual({p.stem for p in actions.glob("mme_detach*")},
                         {"mme_detach_fitting_from_player","mme_detach_fitting_from_ally"})
        service = script("MMEVendorServices")
        branch = service.split('If request == "detach"')[1].split('If result == ""')[0]
        for check in ["GetClass(who, previous)", "No separate fitting", 'request = "remove:" + fitting']:
            self.assertIn(check,branch)
        for forbidden in ["TakeOff(", "UnequipItem(", "ReleaseQuiet("]:
            self.assertNotIn(forbidden,branch)
        for role in ("player", "ally"):
            self.assertIn("clothes stay on", (actions/f"mme_detach_fitting_from_{role}.yaml").read_text())
            self.assertIn("entire outfit", (actions/f"mme_take_off_special_armor_for_{role}.yaml").read_text())

    def test_player_choices_match_the_worn_item(self):
        context = script("MMEArmorContext")
        for action, flag in [("fit_milk_to","CanFit"), ("fit_dwemer_to","CanFit"),
                             ("fit_living_to","CanFit"), ("fit_parasite_to","CanFit"),
                             ("take_off_special_armor_for","Special"), ("detach_fitting_from","CanDetach"),
                             ("refit","CanRefit"), ("unlock_timed_armor_for","Locked")]:
            filename = "mme_refit_player_milking_gear" if action == "refit" else "mme_" + action + "_player"
            yaml = (ROOT/"SkyrimNet/actions"/(filename + ".yaml")).read_text()
            key = "MMEExtensions.TimedArmor.Locked" if flag == "Locked" else "MME.Prompt." + flag
            self.assertIn('["GetIntValue", "player", "' + key + '"]', yaml)
            self.assertIn(key, script("MMETimedArmorLock") if flag == "Locked" else context)
        self.assertIn("canService && added > 0",context)
        self.assertIn("canService && added > 0 && !MMETimedArmorLock.IsLocked(target)",context)
        self.assertIn('tag != MMEExtensionsNative.GetDwemerAttachmentTag(who, item)',script("MMEVendorServices"))

    def test_detach_never_authorizes_unlock(self):
        service = script("MMEVendorServices").split('String[] parts = StringUtil.Split(request')[1].split('EndFunction')[0]
        self.assertNotIn('ReleaseQuiet', service)
        self.assertLess(service.index("If MMETimedArmorLock.IsLocked(who)"),service.index('MMEItemAttachments.ServiceState'))
        self.assertIn('!Qualified(vendor, who, milk',service)

    def test_skyrimnet_shows_fittings_to_the_right_helpers(self):
        # Keep the visible choices in step with the trade checks in Papyrus.
        service = script("MMEVendorServices").split("Bool Function Skilled(")[1].split("Bool experienced")[0]
        trades = {"smith": ("JobBlacksmithFaction",), "mage": ("JobApothecaryFaction", "JobCourtWizardFaction")}
        skills = {"smith": ("Smithing",), "mage": ("Alchemy", "Enchanting", "Alteration", "Restoration", "Conjuration")}
        self.assertEqual(set(re.findall(r'GetBaseActorValue\("(\w+)"\) >= 50', service)), set(skills["smith"]+skills["mage"]))
        for path in (ROOT/"SkyrimNet/actions").glob("mme_*.yaml"):
            if not path.name.startswith(("mme_fit_", "mme_detach_fitting_", "mme_refit_")):
                continue
            jobs = ("smith","mage") if "detach" in path.name else ("mage",) if any(k in path.name for k in ("living","parasite")) else ("smith",)
            groups = path.read_text().split("  - conditions:")
            self.assertEqual(len(groups), 3, path.name)
            self.assertIn('logicalOperator: "AND"', groups[1])
            self.assertIn('logicalOperator: "OR"\n    required: true', groups[2])
            fields = re.findall(r'decoratorName: "(\w+)"\s+arguments: \["currentActor", "(\w+)"\]\s+comparisonOperator: "(\S+)"\s+expectedValue: (\w+)', groups[2])
            expected = [("is_in_faction", name, "==", "true") for job in jobs for name in trades[job]]
            expected += [("get_base_actor_value", skill, ">=", "50") for job in jobs for skill in skills[job]]
            self.assertCountEqual(fields, expected, path.name)

    def test_helper_and_wearer_get_distinct_instructions(self):
        # The helper may see only the category before deciding whether to act.
        actions = ROOT/"SkyrimNet/actions"
        def description(filename):
            text = (actions/filename).read_text()
            return re.search(r'^description: "(.+)"', text, re.M)[1]
        rule = description("mmearmor.yaml")
        for word in ("someone else", "starts work", "fitting", "detaching", "unlocking", "resizing", "removing"):
            self.assertIn(word, rule)
        bio = (ROOT/"SkyrimNet/prompts/0260_mme_extensions_milkmaid.prompt").read_text()
        self.assertIn("let the helper act", bio)
        for role in ("player", "ally"):
            wearer = "named ally" if role == "ally" else "player"
            for kind, item in (("milk", "milking"), ("living", "living"), ("parasite", "parasite"), ("dwemer", "Dwemer")):
                text = description(f"mme_fit_{kind}_to_{role}.yaml")
                self.assertIn(wearer, text)
                self.assertIn(item, text)
                self.assertEqual("Milk Maid" in text, role == "player")
            for action in ("detach_fitting_from", "take_off_special_armor_for", "unlock_timed_armor_for"):
                text = description(f"mme_{action}_{role}.yaml")
                self.assertIn(wearer, text)
                if action.startswith("detach"):
                    for word in ("device", "growth", "parasite", "clothes stay on"):
                        self.assertIn(word, text)
                else:
                    self.assertIn("Fittings stay attached", text)
                    self.assertIn("unlocks" if action.startswith("unlock") else "entire outfit", text)
        refit = description("mme_refit_player_milking_gear.yaml")
        for word in ("resizes", "player", "tight"):
            self.assertIn(word, refit)

    def test_dialogue_stays_in_character(self):
        for path in (ROOT/"SkyrimNet/actions").glob("*.yaml"):
            body = path.read_text()
            description = re.search(r'^description: "(.+)"', body, re.M)[1]
            # SkyrimNet supplies the action format. Describe when the work happens.
            if "customCategory: mmearmor" in body or "BuyAllMilkFromPlayer" in body:
                self.assertTrue(description.startswith("When "), path.name)
                limit = 30 if "BuyAllMilkFromPlayer" in body else 22
                self.assertLessEqual(len(description.split()), limit, path.name)
                self.assertNotRegex(description, r"ACTION:|PARAMS:|[{}]")
            self.assertNotRegex(description, r"MME|OStim|Papyrus|MCP|API|inventory")
            if "BuyAllMilkFromPlayer" in body:
                for phrase in ("all the player's bottled milk", "means", "reason", "buys", "quotes alone", "without numbers", "fair price", "one payment"):
                    self.assertIn(phrase, body)
            if path.name.startswith(("mme_detach_", "mme_fit_")) and ("living" in path.name or "parasite" in path.name):
                self.assertIn("JobApothecaryFaction", body)
                self.assertIn("JobCourtWizardFaction", body)
            if "UnlockTimedArmor" in body:
                self.assertIn("familiar", description)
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

    def test_original_sale_routes_keep_their_category_private(self):
        original = (ROOT/"Source/MMECompatibilityOverrides/MilkECON.psc").read_text()
        sale = original.split("Function InitiateDialogueTrade(")[1].split("EndFunction")[0]
        self.assertNotIn("MilkTypeFormList", sale)
        self.assertNotIn("Utility.Wait", sale)
        self.assertIn("MMEMilkTrade.CategoryTrade(akActor, MilkQ, MilkType, True, None)", sale)
        routed = []
        conditions = NS(MME_SimpleMilkPotions=False)
        env = dict(MilkQ=NS(MilkQC=conditions), MMEMilkTrade=NS(CategoryTrade=lambda *args: routed.append(args[2])))
        exec(translate("InitiateDialogueTrade", "akActor, MilkType", original), env)
        for simple in [False, True]:
            conditions.MME_SimpleMilkPotions = simple
            for category in range(7):
                env["InitiateDialogueTrade"]("Player", category)
        self.assertEqual(routed, [1, 2, 3, 4, 5, 3, 3, 3, 4, 5])

    def test_category_quotes_removals_and_revalidation(self):
        # Run the shipping sale logic against a mixed inventory and stale shared list.
        code = script("MMEMilkTrade").replace(" as Potion", "").replace("Form[] ", "").replace("Potion ", "")
        code = re.sub(r"(?m)^( +)(Int\[\] held|item)$", r"\1\2 = None", code)
        code = code.replace("held.Length / 2", "held.Length // 2")
        kinds = {"basic": 15, "race": 8, "other": 11, "special": 12}
        inventory = {}
        prompts, paid = [], []
        def show(*args):
            prompts.append(args)
            return answer()
        def sell(market, gross, tax, upkeep, who):
            paid.append((market, gross, tax, upkeep))
            inventory["gold"] += gross - tax - upkeep
        def remove(item, count, silent):
            if item != stuck:
                inventory[item] -= count
        def snapshot(_):
            stock = [0]
            for item in kinds:
                if inventory[item] > 0:
                    stock.extend([item, inventory[item]])
                    stock[0] += inventory[item]
            return stock
        player = NS(GetCurrentLocation=lambda: 7, GetItemCount=inventory.get, RemoveItem=remove,
                    AddItem=lambda item, count, silent: inventory.update({item: inventory[item] + count}))
        message = NS(Show=show)
        economy = NS(GetMarketIndexFromLocation=lambda x: x, MarketNames=list(range(10)), MilkNames=list(range(12)),
                     CurrentDemand=lambda i: 8, GetRaceIndexFromMilk=kinds.get, CalculateBaseTrade=lambda item, count: count * 10,
                     GetUpkeepCost=lambda count: count * 2, CalculateServiceTax=lambda i, gross: gross // 10,
                     Gold="gold", MilkTradeDialogue5=message, MilkTradeDialogue=message, SellMilkDialogue=sell)
        catalog = NS(GetSize=lambda: 4, HasForm=lambda item: True)
        milk = NS(MilkE=economy, MME_Milk_Basic=catalog, MME_Milk_Race=catalog, MME_Milk_Vampire=catalog,
                  MME_Milk_Succubus=catalog, MME_Milk_Werewolf=catalog, MilkPriceMod=1, TimesMilkedMult=20)
        env = dict(add=add, Game=NS(GetPlayer=lambda: player, GetFormEx=lambda item: item),
                   Utility=NS(CreateFormArray=lambda n: [None] * n, CreateIntArray=lambda n: [0] * n),
                   MMEActorDrinkTransaction=NS(IsAvailableAdult=lambda _: True), Math=NS(Floor=math.floor),
                   MMEBottleTrade=NS(SafeStock=snapshot), MMEState=NS(Label=str), Debug=NS(Notification=lambda _: None),
                   MMELocalization=NS(Text=str))
        for method, args in dict(MatchesCategory="category,kind,basic", FeeFree="category,market",
                                 CategoryStock="player,milk,stock,category,counts,kinds", Payout="gross,fees,multiplier",
                                 Restore="player,stock,counts,last", CategoryOffer="player,milk,economy,sell,buyer,category",
                                 CategoryTrade="player,milk,category,sell,buyer").items():
            tree = StringAddition().visit(ast.parse(translate(method, args, code)))
            exec(compile(ast.fix_missing_locations(tree), method, "exec"), env)
        def offer(category):
            inventory.update(dict.fromkeys(kinds, 1), gold=0)
            prompts.clear()
            paid.clear()
            return env["CategoryOffer"](player, milk, economy, True, None, category)
        answer, stuck = lambda: 0, None
        for category, removed, quote in ((1, ["basic"], (20, 2, 2)), (2, ["race", "other"], (50, 4, 5)),
                (3, ["basic", "race", "other"], (70, 6, 7)), (4, ["special"], (20, 2, 2)), (5, list(kinds), (90,))):
            with self.subTest(category=category):
                inventory.update(dict.fromkeys(kinds, 1), gold=0)
                before = inventory.copy()
                preview = env["CategoryTrade"](player, milk, category, False, None)
                self.assertIn(f"|bottles={len(removed)}|gold={quote[0] - sum(quote[1:])}|", preview)
                self.assertIn(f"|gold0={quote[0]}|", preview)
                self.assertEqual(inventory, before)
                self.assertIn("verified=True", offer(category))
                self.assertEqual(prompts, [quote])
                self.assertEqual([k for k in kinds if not inventory[k]], removed)
                self.assertEqual(inventory["gold"], quote[0] - sum(quote[1:]))
        for market in (0, 4):
            player.GetCurrentLocation = lambda: market
            self.assertIn("verified=True", offer(4))
            self.assertEqual(prompts, [(20,)])
            self.assertEqual(paid, [(market, 20, 0, 0)])
        player.GetCurrentLocation = lambda: 7
        answer = lambda: 1
        self.assertIn("cancelled", offer(1))
        self.assertIn("cancelled", offer(4))
        self.assertEqual(prompts, [(20, 2, 2)])
        self.assertFalse(paid)
        answer = lambda: inventory.update(race=2) or 0
        self.assertIn("blocked", offer(2))
        self.assertFalse(paid)
        self.assertEqual(inventory["race"], 2)
        answer = lambda: setattr(milk, "MilkPriceMod", 2) or 0
        self.assertIn("Prices changed", offer(3))
        self.assertFalse(paid)
        self.assertTrue(all(inventory[item] == 1 for item in kinds))
        milk.MilkPriceMod = 1
        answer, stuck = lambda: 0, "other"
        self.assertIn("partial", offer(3))
        self.assertFalse(paid)
        self.assertTrue(all(inventory[item] == 1 for item in kinds))

        stuck = None
        economy.SellMilkDialogue = lambda *args: None
        self.assertIn("partial", offer(5))
        self.assertTrue(all(inventory[item] == 1 for item in kinds))
        self.assertEqual(inventory["gold"], 0)

    def test_sale_rechecks_stock_and_price_before_payment(self):
        code = script("MMEMilkTrade")
        offer = code.split("String Function CategoryOffer(")[1]
        indices = [offer.index(text) for text in ("If !sell", "MilkTradeDialogue5.Show(payoutGold)",
            "CategoryStock(player, milk, current, category, freshCounts, kinds)", "freshCounts[i] != counts[i]",
            "checkPrice != gross", "player.RemoveItem", "economy.SellMilkDialogue", "purse + payoutGold")]
        self.assertEqual(indices, sorted(indices))
        self.assertEqual(offer.count("economy.SellMilkDialogue"), 1)
        self.assertNotIn("MilkTypeFormList", code)
        self.assertNotRegex(code, r"CategoryStock\([^\n]*\bNone\b")
        self.assertIn("FindFirstSupportedMilk(player, milk)", code)
        self.assertNotIn("FindFirstMilkForRecipient", code)
        self.assertNotIn("RegisterForUpdate", code)

    def test_all_actions_have_the_right_actor_and_callback(self):
        build = (ROOT/"build-package.ps1").read_text()
        controller = script("MMEAlertsController")
        count = 0
        for path in (ROOT/"SkyrimNet/actions").glob("*.yaml"):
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
        self.assertEqual(count, 16)
        service = script("MMEVendorServices")
        self.assertIn("IsKnownAlly(who)", service)
        self.assertNotIn("RescueNearbyCompanions", service)
        self.assertIn("FitWornItem(who, item, armorClass, adding, vendor != None)", service)


if __name__ == "__main__":
    unittest.main()
