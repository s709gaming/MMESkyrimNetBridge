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
// The same request works for the player and a selected Maid.
foreach (var topic in mod.DialogTopics.Where(t => t.Responses.Any(i => i.FormKey.ModKey == mod.ModKey && i.FormKey.ID is >= 0xFE3 and <= 0xFE8)))
{
    var prompt = topic.Responses.Single(i => i.FormKey.ID is >= 0xFE3 and <= 0xFE8).Prompt;
    topic.Name = prompt;
    foreach (var info in topic.Responses) info.Prompt = prompt;
}
foreach (var add in new[] { true, false })
{
    var topic = mod.DialogTopics.Single(t => t.FormKey == new FormKey(mod.ModKey, add ? 0x8A3u : 0x8A5u));
    var original = topic.Responses.Single(r => r.FormKey.ID == (add ? 0x8A4u : 0x8A6u));
    string prompt = add ? "Could you fit one of those kinky Dwemer contraptions inside a suit of armor?"
                        : "Could you take the Dwemer attachment out?";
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
    picker.Responses.Single().Text = add ? "Who gets the Dwemer attachment?" : "Whose Dwemer attachment should I remove?";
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
string[] fittingLines = {
    "You Milk Maids do plenty for folks around here. I'll fit the collection pieces. On the house.",
    "Me? Well, maybe it's time I tested my own handiwork.",
    "She does plenty for folks around here. I'll fit her collection pieces. On the house.",
    "A little more breathing room for the girls? Consider it done. On the house.",
    "Oh, thank the Divines. I was about to hammer around the problem.",
    "Her girls need a little breathing room? I'll take care of it. On the house.",
    "I know just the thing. A naughty little creature, very affectionate, and surprisingly good at helping a Milk Maid find relief.",
    "For me? I suppose I ought to try my own remedies.",
    "I know just the thing for her. A naughty little creature, very affectionate.",
    "Had enough of your little friend already? Shame. It seemed rather attached to you.",
    "Mine? Good. It's getting jealous of my mortar and pestle.",
    "Has she had enough of her little friend already? Shame. It seemed rather attached to her.",
    "My kind of woman! I know just the thing. It'll wrap around you very nicely.",
    "Me? Purely for research, of course.",
    "My kind of woman! I know just the thing. It'll wrap around her very nicely.",
    "Of course. I'll save them for the next gal who might appreciate them.",
    "Mine? Yes, well. Research concluded.",
    "Of course. I'll find her tentacles a more appreciative home.",
    "Damn, girl! Finally, a customer with ambition. I've got just the contraption for you.",
    "On me? Well, a smith ought to test her own work.",
    "For her? I've got just the contraption.",
    "Ha! I was wondering when you'd be back. Hold still, I'll save it for the next brave volunteer.",
    "Mine? Good. I could use a little peace and quiet.",
    "I'll give her girls a break. This little marvel can wait.",
};
for (int i = 0; i < fittingLines.Length; ++i) {
    var key = new FormKey(mod.ModKey, (uint)(i < 18 ? 0xFB3 + 2 * i : 0xF82 + 2 * (i - 18)));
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
