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
