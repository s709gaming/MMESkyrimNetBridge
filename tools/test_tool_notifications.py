"""Run the notification rules without opening Skyrim or modifying a save."""
import json
from pathlib import Path
import re
from types import SimpleNamespace as NS
import unittest
from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
S = ROOT / "Source/Scripts"
CODE = (S / "MMEToolNotifications.psc").read_text()
MENU = (S / "MMEAlertsMCM.psc").read_text()


class Notices(unittest.TestCase):
    def setUp(self):
        self.enabled = True
        self.messages = []
        self.player = object()
        self.npc = NS(GetDisplayName=lambda: "Lydia")
        self.values = {"body.landingVolume": "200.000000"}
        strings = NS(Find=lambda text, word: text.lower().find(word.lower()),
                     GetLength=len, GetNthChar=lambda text, i: text[i],
                     Substring=lambda text, start, count: text[start:start+count],
                     Split=lambda text, sep: text.split(sep))
        self.env = env = dict(
            StringUtil=strings, JsonUtil=NS(GetIntValue=lambda *a: int(self.enabled)),
            MMELocalization=NS(Text=str), MMEAlertsSkyrimNet=NS(ReplaceAll=str.replace),
            Game=NS(GetPlayer=lambda: self.player), MMEActions=NS(Resolve=lambda ref: self.npc),
            MMETimedArmorLock=NS(WithArtisanHint=lambda line,who,source: line+" Find a talented artisan!" if who==self.npc and source=="Requested lock" else line),
            MMELog=NS(MasterDiagnostic=lambda s: None), Debug=NS(Notification=self.messages.append),
            MMEExtensionsNative=NS(Localize=str, SameToolValue=lambda a,b: float(a)==float(b)),
            MMEMCMSettings=NS(Request=lambda key,*args: self.values[key]),
            MMEMenuCatalog=NS(FindRow=lambda key: ["landingVolume","float_slider","200","Landing Volume"],
                              SliderChoices=lambda field: "range|0|300|5|%"))
        source = CODE.replace(' + success)', ' + str(success))').replace('String caption\n','String caption = ""\n')
        for name, params in re.findall(r'Function (\w+)\(([^)]*)\) Global', source):
            args = ', '.join(p.strip().split(' ',1)[1] for p in params.split(',') if p.strip())
            # Keep "as" inside display text out of the translator's cast check.
            code = translate(name, args, source.replace(" as a Milk Maid.", " @ a Milk Maid."))
            exec(code.replace(" @ a Milk Maid.", " as a Milk Maid."), env)
        self.n = NS(**env)
        env["MMEToolNotifications"] = self.n

    def test_catalog_and_quiet_reads(self):
        tools = re.findall(r'^    \{"(mme_\w+)",([^\n]+)', (ROOT/'src/ToolBridge.cpp').read_text(), re.M)
        self.assertGreaterEqual(len(tools), 28)
        for name, row in tools:
            write = ', true}' in row
            self.assertEqual(self.n.IsWrite(name), write, name)
            self.n.Rejected(name)
            self.assertEqual(len(self.messages), int(write), name)
            self.messages.clear()
            if not write:
                self.n.Result(name, [], "status", "{}")
                self.assertEqual(self.messages, [])

    def test_market_write_receipt(self):
        self.n.Result("mme_set_milk_craze", [], "", '{"stage":"updated"}')
        self.assertEqual(len(self.messages), 1)

    def test_follower_receipts(self):
        for stage in ("following", "dismissed", "already_following", "queued", "no_payment", "waiting", "working", "resumed", "unchanged"):
            self.n.Result("mme_follower", [], "stage="+stage, json.dumps({"stage":stage}))
        self.assertEqual(self.messages, [])
        self.n.Result("mme_follower", [], "stage=following", '{"error":"invalid reply"}')
        self.assertIn("could not complete", self.messages.pop())
        for stage, message in (("stale", "list changed"), ("disabled", "are off"), ("busy_actor", "busy"), ("release_failed", "could not complete")):
            self.n.Result("mme_follower", [], "stage="+stage, "{}")
            self.assertIn(message, self.messages.pop())
        self.assertEqual(self.messages, [])

    def test_routes_send_one_notice_and_preserve_reply(self):
        env = self.env
        native = env["MMEExtensionsNative"]
        native.PlanTool = lambda *a: ["body.landingVolume","set","200","body.landingVolume","get","-"]
        native.FinishTool = lambda *a: '{"current":"200.000000","verified":true}'
        env["Utility"] = NS(CreateStringArray=lambda length: [""] * int(length))
        exec(translate("RunTool", "toolName, arguments", (S/'MMEExtensionsAPI.psc').read_text()), env)
        def request(key, operation, value, origin):
            if operation == "run_tool":
                return env["RunTool"](key, value)
            return self.values[key]
        env["MMEMCMSettings"].Request = request
        exec(translate("Request", "settingKey, operation, value", re.sub(r'^\{.*$', '', (S/'MMESkyLinkMCM.psc').read_text(), flags=re.M)), env)
        net = re.sub(r'^\{Use a fresh positive.*$', '', MENU, flags=re.M)
        code = translate("MMESetting", "requestId, settingKey, operation, value", net)
        exec(code.replace("MMESettingReply = requestId +", "global MMESettingReply\n    MMESettingReply = str(requestId) +"), env)
        for key,op,arg in [("body.landingVolume","set","200"),("mme_set_setting","run_tool","{}")]:
            sky = env["Request"](key,op,arg)
            env["MMESetting"](42,key,op,arg)
            self.assertEqual(env["MMESettingReply"], "42|" + sky)
            self.assertEqual(self.messages, ["MCP changed Landing Volume to 200%."] * 2)
            self.messages.clear()
        self.n.Direct("invalid","set","invalid","invalid")
        self.assertEqual(self.messages, ["MCP could not change the settings."])

    def test_only_final_results(self):
        for name,reply in [("mme_request_action","stage=completed|requestId=a"),
                           ("mme_scene_start","stage=accepted|requestId=s"),
                           ("mme_scene_cancel","stage=aborted|requestId=s"),
                           ("mme_recover","stage=queued|check=armor"),
                           ("mme_settings_apply","stage=queued|ticket=g")]:
            self.n.Result(name, [], reply, "{}")
        self.assertEqual(self.messages, [])
        self.n.Action("create_maid", self.npc, "completed|registered=True")
        self.n.Action("self_milk", self.player, "declined")
        self.n.Group("stage=partial|verified=False|written=2")
        self.n.Group("stage=checked|verified=True|written=3")
        self.n.ArmorResult(self.player, False)
        self.assertEqual(self.messages, ["MCP registered Lydia as a Milk Maid.",
            "MCP could not confirm milking.", "MCP stopped early. Check which settings changed.",
            "MCP saved the settings.", "MCP could not confirm armor removal."])

    def test_scene_ticket_only_once_in_both_variants(self):
        for folder in [S, ROOT/'fomod/choices/ostim-only/Source/Scripts']:
            debug = (folder/'MMEDebug.psc').read_text()
            env = self.env
            env["MMEExtensionsNative"].GetMovementSlapSession = lambda: 2
            code = translate("ReportToolScene","",debug)
            exec(code.replace("():","():\n    global BFToolReported, BFToolCancel",1),env)
            env.update(BFToolTicket="",BFToolReported=False,BFToolCancel=False,BFState="started",BFEpoch=2)
            report=env["ReportToolScene"]
            report()
            env.update(BFToolTicket="s", BFState="accepted")
            report()
            env.update(BFState="started",BFEpoch=1)
            report()
            self.assertFalse(self.messages)
            env.update(BFEpoch=2)
            report()
            report()
            env.update(BFToolCancel=True,BFCancelled=True,BFState="aborted")
            report()
            report()
            self.assertEqual(self.messages, ["MCP started breastfeeding.", "MCP stopped breastfeeding."])
            self.messages.clear()

    def test_armor_completion_and_duplicate_event(self):
        env = self.env
        pending = ["Requested recovery"]
        env.update(GetPendingActorsKey=lambda:"actors", GetPendingArmorKey=lambda:"armor",
                   GetPendingDeadlineKey=lambda:"deadline",
                   StorageUtil=NS(GetStringValue=lambda *a: pending[0] if pending else "",
                                  UnsetStringValue=lambda *a: bool(pending and pending.pop()),
                                  UnsetFormValue=lambda *a: None, UnsetFloatValue=lambda *a: None,
                                  FormListRemove=lambda *a: None))
        source = (S/"MMEArmorRemoval.psc").read_text()
        exec(translate("ClearVerification","target, removed",source),env)
        clear = env["ClearVerification"]
        clear(self.npc, True)
        clear(self.npc, False)
        pending.append("Internal")
        clear(self.npc, True)
        self.assertEqual(self.messages, ["MCP removed armor from Lydia."])
        pending.append("Requested recovery")
        clear(self.npc, False)
        self.assertEqual(self.messages[-1],"MCP could not confirm armor removal.")

    def test_verified_changes_and_privacy(self):
        cases = [
            ("mme_adjust_maid",["28","adjust_maid","level:5"],"stage=checked",{"verified":True},"Lydia"),
            ("mme_adjust_maid",["28","adjust_maid","soreness:2"],"stage=checked",{"verified":False},"not confirm"),
            ("mme_chest",["3","test_chest","transform"],"stage=checked",{"verified":True},"mimic"),
            ("mme_recover",["3","recover_actor","unlock"],"stage=checked",{"verified":True},"lock"),
            ("mme_bug_report",[],"path=private",{"saved":True,"path":"private"},"saved"),
            ("mme_regression",[],"failed",{"stage":"failed"},"failed"),
            ("mme_set_setting",[],"invalid",{"error":"private"},"could not")]
        for name,calls,reply,data,fragment in cases:
            self.n.Result(name,calls,reply,json.dumps(data,separators=(',',':')))
            self.assertEqual(len(self.messages), 1)
            self.assertIn(fragment,self.messages[0])
            self.assertNotIn("private",self.messages.pop())
        self.n.Show("x"*89,True)
        self.n.Show("x"*90,True)
        self.n.Show("bad\nname")
        self.n.Show("<markup>")
        self.assertEqual(len(self.messages[0]),89)
        for text in self.messages[1:]:
            self.assertTrue(text.startswith("MCP ") and len(text)<90)
        self.enabled=False
        self.messages.clear()
        self.n.Action("create_maid",self.npc,"completed|registered=True")
        self.n.Rejected("mme_chest")
        self.assertFalse(self.messages)

    def test_smith_waits_for_the_right_armor_and_only_reports_once(self):
        env = self.env
        source = (S/"MMEArmorRemoval.psc").read_text()
        store = {"armor":"suit", "MME.Armor.Helper":"Adrianne",
                 "MMEExtensions.ArmorRemoval.PendingSource":"Smith removal"}
        def unset(who,key):
            return store.pop(key,None) is not None
        env.update(GetPendingActorsKey=lambda:"actors", GetPendingArmorKey=lambda:"armor",
                   GetPendingDeadlineKey=lambda:"deadline",
                   StorageUtil=NS(GetStringValue=lambda who,key,default:store.get(key,default),
                                  GetFormValue=lambda who,key,default:store.get(key,default),
                                  UnsetStringValue=unset,UnsetFormValue=unset,UnsetFloatValue=unset,
                                  FormListRemove=lambda *a:None),
                   MMEArmorNotices=NS(VendorRemoved=lambda helper,target:self.messages.append((helper,"remove")),
                                      Blocked=self.messages.append))
        exec(translate("ClearVerification","target,removed",source),env)
        exec(translate("HandleArmorUnequipped","target,targetArmor",source),env)
        self.npc.IsEquipped=lambda item:True
        env["HandleArmorUnequipped"](self.npc,"suit")
        self.npc.IsEquipped=lambda item:False
        env["HandleArmorUnequipped"](self.npc,"boots")
        self.assertFalse(self.messages)
        env["HandleArmorUnequipped"](self.npc,"suit")
        env["ClearVerification"](self.npc,True)
        self.assertEqual(self.messages,[("Adrianne","remove")])
        self.assertFalse(store)
        store.update({"MME.Armor.Helper":"Adrianne","MMEExtensions.ArmorRemoval.PendingSource":"Smith removal"})
        env["ClearVerification"](self.npc,False)
        self.assertEqual(self.messages[-1],"still_worn")
        self.assertFalse(store)

    def test_armor_changes_are_specific_and_respect_the_switch(self):
        for tool,action,word in [('mme_armor_conversion','add:milk','added'),
                                 ('mme_armor_conversion','remove:living','detached'),
                                 ('mme_armor_service','unlock','released'),
                                 ('mme_armor_service','refit','resized'),
                                 ('mme_armor_service','lock:2','locked')]:
            for enabled in (True,False):
                self.enabled=enabled
                self.n.Result(tool,["28","service_armor",action],"stage=checked",'{"verified":true}')
                self.assertEqual(len(self.messages),int(enabled))
                if enabled:
                    notice=self.messages.pop()
                    self.assertIn(word,notice)
                    self.assertEqual("talented artisan" in notice,action=="lock:2")

    def test_examples_and_localized_templates(self):
        examples = re.findall(r"^; (MCP .+)$", CODE, re.M)
        self.assertEqual(len(examples), 5)
        self.assertTrue(all(len(text)<90 for text in examples))
        english = set(re.findall(r'MMELocalization.Text\("([^"]+)"\)', CODE)) - {"Unknown","Player"}
        for language in ("ru","ko","zh-CN"):
            tr=json.loads((ROOT/f"tools/localization/manual_{language}.json").read_text(encoding="utf-8"))
            for key in english:
                self.assertLess(len(tr[key]),90)
                self.assertEqual(sorted(re.findall(r"{\w+}",key)),sorted(re.findall(r"{\w+}",tr[key])))


if __name__ == "__main__":
    unittest.main()
