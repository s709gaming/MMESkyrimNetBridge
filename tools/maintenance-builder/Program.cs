using Mutagen.Bethesda.Plugins.Binary.Parameters;
using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;
if(args.Length != 3) throw new ArgumentException("Usage: maintenance-builder MMEAlert.esp MilkModNEW.esp output/MMEAlert.esp");
var mod=SkyrimMod.CreateFromBinary(args[0], SkyrimRelease.SkyrimSE);
var original=SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
var topicKey=new FormKey(original.ModKey,0x062E95);
var infoKey=new FormKey(original.ModKey,0x05FE0F);
var topic=mod.DialogTopics.Single(x=>x.FormKey==topicKey);
var info=topic.Responses.SingleOrDefault(x=>x.FormKey==infoKey);
if (info == null) {
    info=original.DialogTopics.Single(x=>x.FormKey==topicKey).Responses.Single(x=>x.FormKey==infoKey).DeepCopy();
    topic.Responses.Add(info);
}
// Keep the conversion fragment and any newer wording already present in the extension.
if (info.Prompt?.String == "Would you like to become Milkmaid?")
    info.Prompt="Would you like to become a Milk Maid?";
var before=mod.EnumerateMajorRecords().ToDictionary(x=>x.FormKey,x=>x.DeepCopy());
// Keep each original response, its conditions and its attached scripts.
var lines = new Dictionary<FormKey,(string prompt,string reply)>();
void Wording(uint parent, uint id, string prompt, string reply, bool ostim = false) {
    var key = new FormKey(ostim ? mod.ModKey : original.ModKey, id);
    var parentKey = new FormKey(key.ModKey, parent);
    var target = mod.DialogTopics.SingleOrDefault(t=>t.FormKey==parentKey);
    if (target == null) {
        target = original.DialogTopics.Single(t=>t.FormKey==parentKey).DeepCopy();
        target.Responses.Clear();
        mod.DialogTopics.Add(target);
    }
    var line = target.Responses.SingleOrDefault(r=>r.FormKey==key);
    if (line == null) {
        line = original.DialogTopics.Single(t=>t.FormKey==parentKey).Responses.Single(r=>r.FormKey==key).DeepCopy();
        target.Responses.Add(line);
    }
    var caption = (ostim ? "(OStim) " : "") + prompt;
    line.Prompt = caption;
    line.Responses.Single().Text = reply;
    lines.Add(key,(caption,reply));
}
foreach(bool ostim in new[]{false,true}) {
    Wording(ostim ? 0x85Du : 0x62E8Fu, ostim ? 0x860u : 0x5FE0Eu,
        "My cups are overflowing! Care to help yourself to a little refreshment?",
        "Oh, darling, I'd hate to see a single drop go to waste!", ostim);
    Wording(ostim ? 0x85Bu : 0x62E91u, ostim ? 0x85Fu : 0x5FE12u,
        "Those lovely jugs look awfully heavy. Shall I lighten the load?",
        "Please do! They've been begging for a little attention!", ostim);
}
Wording(0x65F11,0x65F12,"Actually... never mind.","Oh, you tease! Getting my hopes up and leaving me high and dry!");
var greeting = mod.DialogTopics.SelectMany(t=>t.Responses).Single(r=>r.FormKey==new FormKey(original.ModKey,0x6544B));
foreach (uint id in new uint[]{0x87F,0x87A}) {
    var link = greeting.LinkTo.Single(l=>l.FormKey==new FormKey(mod.ModKey,id));
    greeting.LinkTo.Remove(link);
    greeting.LinkTo.Insert(0,link);
}
Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(args[2]))!);
mod.WriteToBinary(args[2],new BinaryWriteParameters { MastersListContent=MastersListContentOption.NoCheck, MastersListOrdering=MastersListOrderingOption.NoCheck });
var check=SkyrimMod.CreateFromBinary(args[2],SkyrimRelease.SkyrimSE);
var originals=original.EnumerateMajorRecords().ToDictionary(r=>r.FormKey);
var expected=mod.EnumerateMajorRecords().ToDictionary(r=>r.FormKey);
foreach(var item in check.EnumerateMajorRecords()) {
    if(!expected[item.FormKey].Equals(item)) throw new Exception("Roundtrip changed "+item.FormKey);
    if(item is DialogResponses line && lines.TryGetValue(item.FormKey,out var wording)) {
        var prior=(DialogResponses)(before.GetValueOrDefault(item.FormKey) ?? originals[item.FormKey]);
        if(line.Prompt!=wording.prompt || line.Responses.Single().Text!=wording.reply) throw new Exception("Text mismatch");
        var restored=line.DeepCopy();
        restored.Prompt=prior.Prompt;
        restored.Responses.Single().Text=prior.Responses.Single().Text;
        if(!restored.Equals(prior)) throw new Exception("Dialogue behavior changed "+item.FormKey);
    }
}
if(check.EnumerateMajorRecords().Count()!=expected.Count) throw new Exception("Missing records");
Console.WriteLine("Verified five dialogue pairs and the order of both conversion links.");
