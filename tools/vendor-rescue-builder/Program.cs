using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Plugins.Binary.Parameters;
using Mutagen.Bethesda.Skyrim;

const string openingPrompt = "Could you help me or my followers with a rather embarrassing armor accident?";
const string selfPrompt = "Mine. I'd like to slip into something that lets me slip back out.";
const string groupPrompt = "My followers'. Could you get them out of those clingy things?";
var release = SkyrimRelease.SkyrimSE;
var mod = SkyrimMod.CreateFromBinary(args[0], release);
var self = mod.DialogTopics.Single(t => t.EditorID == "MMEExt_TrapArmorRemovalTopic");
var group = mod.DialogTopics.Single(t => t.EditorID == "MMEExt_FollowerArmorRescueTopic");
var removeMilk = mod.DialogTopics.SelectMany(t => t.Responses)
    .Single(i => i.EditorID == "MMEExt_BlacksmithRemoveMilkArmor");
removeMilk.Responses.Single().Text = "A little more breathing room for the girls? Consider it done. On the house.";
var openingKey = FormKey.Factory("06544B:MilkModNEW.esp");
var opening = mod.DialogTopics.SelectMany(t => t.Responses).Single(i => i.FormKey == openingKey);
var enabledKey = new FormKey(mod.ModKey, 0xFDE);
var priorSwitch = mod.Globals.SingleOrDefault(g => g.FormKey == enabledKey);
if (priorSwitch == null)
{
    if (mod.EnumerateMajorRecords().Any(r => r.FormKey == enabledKey))
        throw new InvalidDataException("Vendor master switch FormID is occupied");
    mod.Globals.Add(new GlobalFloat(enabledKey, release) { EditorID = "MMEExt_VendorRescueEnabled", Data = 1 });
}
else if (priorSwitch.EditorID != "MMEExt_VendorRescueEnabled")
    throw new InvalidDataException("Vendor master switch FormID is occupied");
var parent = mod.DialogTopics.SingleOrDefault(t => t.EditorID == "MMEExt_VendorArmorHelp") ?? mod.DialogTopics.AddNew();
parent.EditorID = "MMEExt_VendorArmorHelp";
parent.Name = openingPrompt;
parent.Quest = self.Quest;
parent.Branch = self.Branch;
parent.Category = self.Category;
parent.Subtype = self.Subtype;
parent.SubtypeName = self.SubtypeName;
parent.Priority = self.Priority;
var question = parent.Responses.SingleOrDefault();
if (question == null)
{
    question = new DialogResponses(mod.GetNextFormKey(), release);
    parent.Responses.Add(question);
}
question.Prompt = openingPrompt;
question.Conditions.Clear();
question.LinkTo.Clear();
question.Responses.Clear();
question.Topic.SetTo(parent.FormKey);
question.Responses.Add(self.Responses.Single(i => i.EditorID == "MMEExt_TrapArmorRemoval").Responses[0].DeepCopy());
question.Responses[0].Text = "Whose armor has gotten a little too attached?";
var master = new GetGlobalValueConditionData();
master.Global.Link.SetTo(enabledKey);
question.Conditions.Add(new ConditionFloat { ComparisonValue = 1, Data = master });
uint[] factions = [0x051596, 0x05091D, 0x05091C, 0x05091E];
foreach (var faction in factions)
{
    var check = new GetInFactionConditionData();
    check.Faction.Link.SetTo(new FormKey(ModKey.FromFileName("Skyrim.esm"), faction));
    question.Conditions.Add(new ConditionFloat {
        ComparisonValue = 1, Data = check,
        Flags = faction == factions[1] || faction == factions[2] ? Condition.Flag.OR : 0
    });
}
// Keep the original smith INFOs and the same removal scripts for all three trades.
string[] trades = ["", "Alchemist", "Mage"];
string[] playerReplies = [
    "Defeated by your own wardrobe? Hold still. I've got a remarkably gentle touch for someone who swings a hammer.",
    "Oh, a rather intimate predicament! I've just the remedy for unwanted attachments.",
    "A little magical undressing? How refreshing. Usually, they ask me to enchant their clothes."
];
string[] followerReplies = [
    "Line them up. I've been getting people out of tight situations for years.",
    "Send them over. I've a wonderful little remedy for excessively affectionate armor.",
    "Gather them round. Last time I tried this, someone lost a perfectly good pair of trousers."
];
foreach (var (topic, prompt, id, replies) in new[] {
    (self, selfPrompt, "MMEExt_TrapArmorRemoval", playerReplies),
    (group, groupPrompt, "MMEExt_FollowerArmorRescue", followerReplies)
})
{
    topic.Name = prompt;
    var original = topic.Responses.Single(i => i.EditorID == id);
    for (int trade = 0; trade < trades.Length; trade++)
    {
        var name = id + trades[trade];
        var info = topic.Responses.SingleOrDefault(i => i.EditorID == name);
        if (info == null)
        {
            info = original.Duplicate(mod.GetNextFormKey());
            info.EditorID = name;
            topic.Responses.Add(info);
        }
        info.Prompt = prompt;
        info.Responses.Single().Text = replies[trade];
        info.Conditions.Clear();
        // A merchant with several trades gets one reply, in the same order as the menu.
        for (int i = 0; i <= trade; i++)
        {
            var role = new GetInFactionConditionData();
            role.Faction.Link.SetTo(new FormKey(ModKey.FromFileName("Skyrim.esm"), factions[i + 1]));
            info.Conditions.Add(new ConditionFloat { ComparisonValue = i == trade ? 1 : 0, Data = role });
        }
    }
    opening.LinkTo.RemoveAll(link => link.FormKey == topic.FormKey);
    question.LinkTo.Add(topic.FormKey);
}
if (!opening.LinkTo.Any(link => link.FormKey == parent.FormKey)) opening.LinkTo.Add(parent.FormKey);
// Keep the request identical whether or not a wearer picker follows.
string[] requests = [
    "Could you add some milking fittings to an outfit?",
    "Could you remove some milking fittings?",
    "Could you slip a little creature into an outfit?",
    "Could you coax a little creature out of an outfit?",
    "Could you conjure some kinky tentacles into an outfit?",
    "Could you remove some rather clingy tentacles?",
    "Could you fit one of those buzzing little Dwemer toys into an outfit?",
    "Could you remove a buzzing Dwemer toy?",
];
string[] questions = [
    "Whose girls are we putting to work?",
    "Whose girls need a little breathing room?",
    "Who needs a little extra affection?",
    "Who's had enough affection?",
    "Who's feeling a little adventurous?",
    "Whose tentacles need a new home?",
    "Who deserves a little extra buzz?",
    "Whose Dwemer attachment should I remove?",
];
for (int route = 0; route < 6; ++route)
{
    var key = new FormKey(mod.ModKey, (uint)(0xFE3 + route));
    var topic = mod.DialogTopics.Single(t => t.Responses.Any(i => i.FormKey == key));
    topic.Name = requests[route];
    foreach (var info in topic.Responses) info.Prompt = requests[route];
    topic.Responses.Single(i => i.FormKey == key).Responses.Single().Text = questions[route];
}
foreach (var add in new[] { true, false })
{
    var topic = mod.DialogTopics.Single(t => t.FormKey == new FormKey(mod.ModKey, add ? 0x8A3u : 0x8A5u));
    var original = topic.Responses.Single(r => r.FormKey.ID == (add ? 0x8A4u : 0x8A6u));
    int route = add ? 6 : 7;
    string prompt = requests[route];
    original.Prompt = prompt;
    topic.Name = prompt;
    var key = new FormKey(mod.ModKey, add ? 0xF80u : 0xF81u);
    var picker = topic.Responses.SingleOrDefault(i => i.FormKey == key);
    if (picker == null)
    {
        if (mod.EnumerateMajorRecords().Any(r => r.FormKey == key))
            throw new InvalidDataException($"Occupied Dwemer picker {key}");
        picker = original.Duplicate(key);
        picker.EditorID = original.EditorID + "Recipients";
        topic.Responses.Add(picker);
    }
    if (picker.EditorID != original.EditorID + "Recipients")
        throw new InvalidDataException($"Wrong Dwemer picker {key}");
    picker.Prompt = prompt;
    picker.Responses.Single().Text = questions[route];
    var fragments = picker.VirtualMachineAdapter!.ScriptFragments!;
    fragments.OnBegin!.FragmentName = "Fragment_AskWearer";
    fragments.OnEnd!.FragmentName = add ? "Fragment_PickInstallDwemerAttachment" : "Fragment_PickRemoveDwemerAttachment";
    picker.Conditions.Clear();
    foreach (int state in new[] { add ? 5 : 6, 7 })
    {
        var gate = new GetGlobalValueConditionData();
        gate.Global.Link.SetTo(new FormKey(mod.ModKey, 0x8A2));
        picker.Conditions.Add(new ConditionFloat { Data = gate, ComparisonValue = state,
            Flags = state == 7 ? 0 : Condition.Flag.OR });
    }
}
// Standalone Say topics keep the response voiced without adding menu choices.
// Each trio addresses the player, the artisan, then another Maid.
string[] fittingLines = [
    "You're all fitted! Those girls are officially open for business!",
    "I'm all fitted! My girls are officially open for business!",
    "She's all fitted! Those girls are officially open for business!",
    "I've taken your milking cups off. Let those girls breathe!",
    "I've taken my milking cups off. Let these girls breathe!",
    "I've taken her milking cups off. Let those girls breathe!",
    "Oh, it likes you already! Just look at those happy little wiggles!",
    "Oh, it likes me already! Just look at those happy little wiggles!",
    "Oh, it likes her already! Just look at those happy little wiggles!",
    "There, you're free. Poor little thing was halfway through its supper!",
    "There, I'm free. Poor little thing was halfway through its supper!",
    "There, she's free. Poor little thing was halfway through its supper!",
    "Your enchantment is complete. They're rather curious little fellows!",
    "My enchantment is complete. They're rather curious little fellows!",
    "Her enchantment is complete. They're rather curious little fellows!",
    "You're free of them. Getting the last one to let go took some persuasion!",
    "I'm free of them. Getting the last one to let go took some persuasion!",
    "She's free of them. Getting the last one to let go took some persuasion!",
    "You're all fitted! If your melons start humming, that means it's working.",
    "I'm all fitted! If my melons start humming, that means it's working.",
    "She's all fitted! If her melons start humming, that means it's working.",
    "I've taken your little buzzer out. Missing the buzz already?",
    "I've taken my little buzzer out. Peace and quiet at last!",
    "I've taken her little buzzer out. Peace and quiet at last!",
    "There! You've got a little Dwemer magic between your girls. Mind the tickle!",
    "There! I've got a little Dwemer magic between my girls. Oh, that tickles!",
    "There! She's got a little Dwemer magic between her girls. Mind the tickle!",
];
for (int i = 0; i < fittingLines.Length; ++i) {
    var key = new FormKey(mod.ModKey, (uint)(i >= 24 ? 0xF78 + 2 * (i - 24) : i < 18 ? 0xFB3 + 2 * i : 0xF82 + 2 * (i - 18)));
    var infoKey = new FormKey(mod.ModKey, key.ID + 1);
    string id = $"MMEExt_FittingReply{i:D2}";
    var topic = mod.DialogTopics.SingleOrDefault(t => t.FormKey == key);
    if (topic == null) {
        if (mod.EnumerateMajorRecords().Any(r => r.FormKey == key || r.FormKey == infoKey))
            throw new InvalidDataException($"Occupied fitting FormID {key}");
        topic = new DialogTopic(key, release) {
            EditorID = id, Quest = self.Quest, Category = DialogTopic.CategoryEnum.Scene,
            Subtype = DialogTopic.SubtypeEnum.Scene, SubtypeName = new RecordType("SCEN"), Priority = 50
        };
        var info = new DialogResponses(infoKey, release) {
            Flags = new DialogResponseFlags { Flags = DialogResponses.Flag.ForceSubtitle }
        };
        info.Topic.SetTo(key);
        info.Responses.Add(new DialogResponse { ResponseNumber = 1, Emotion = Emotion.Happy, EmotionValue = 30 });
        topic.Responses.Add(info);
        mod.DialogTopics.Add(topic);
    }
    if (topic.EditorID != id || topic.Responses.Single().FormKey != infoKey)
        throw new InvalidDataException($"Wrong vendor topic {key}");
    topic.Responses.Single().Responses.Single().Text = fittingLines[i];
}
mod.WriteToBinary(args[1], new BinaryWriteParameters {
    MastersListContent = MastersListContentOption.NoCheck, MastersListOrdering = MastersListOrderingOption.NoCheck
});
var output = SkyrimMod.CreateFromBinary(args[1], release);
var entry = output.DialogTopics.SelectMany(t => t.Responses).Single(i => i.FormKey == openingKey);
var menu = output.DialogTopics.Single(t => t.FormKey == parent.FormKey).Responses.Single();
if (entry.LinkTo.Count(l => l.FormKey == parent.FormKey) != 1 ||
    entry.LinkTo.Any(l => l.FormKey == self.FormKey || l.FormKey == group.FormKey) ||
    !menu.LinkTo.Select(l => l.FormKey).SequenceEqual(new[] { self.FormKey, group.FormKey }) ||
    menu.Conditions.Count != 5 || menu.VirtualMachineAdapter != null ||
    !menu.Conditions.SequenceEqual(question.Conditions))
    throw new InvalidDataException("Vendor rescue dialogue graph failed readback");
foreach (var topic in new[] { self, group })
{
    var children = output.DialogTopics.Single(t => t.FormKey == topic.FormKey).Responses;
    if (children.Count != trades.Length || children.Any(child =>
        child.VirtualMachineAdapter?.ScriptFragments?.OnBegin == null ||
        !child.Conditions.SequenceEqual(topic.Responses.Single(i => i.FormKey == child.FormKey).Conditions)))
        throw new InvalidDataException("Check vendor rescue replies and removal scripts.");
}
Console.WriteLine("PASS: one vendor entry, two actions and three trades with separate replies");
