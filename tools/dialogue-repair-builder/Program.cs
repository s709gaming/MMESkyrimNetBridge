using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;

const string OStimNewMilkMaid = "MMEExt_NewMilkMaid";
const string SexLabNewMilkMaid = "MMEExt_SexLabNewMilkMaid";

if (args.Length == 1 && args[0] == "--inspect-mutagen-types")
{
    foreach (var type in new[] { typeof(SkyrimMod), typeof(SkyrimModHeader), typeof(MasterReference), typeof(Mutagen.Bethesda.Plugins.Binary.Parameters.BinaryWriteParameters) })
    {
        Console.WriteLine($"TYPE {type.FullName}");
        foreach (var ctor in type.GetConstructors()) Console.WriteLine($"  CTOR {ctor}");
        foreach (var prop in type.GetProperties()) Console.WriteLine($"  PROP {prop.PropertyType} {prop.Name} write={prop.CanWrite}");
    }
    foreach (var property in typeof(Mutagen.Bethesda.Plugins.Binary.Parameters.BinaryWriteParameters).GetProperties())
        if (property.PropertyType.IsEnum)
            Console.WriteLine($"ENUM {property.Name} {property.PropertyType}: {string.Join(", ", Enum.GetNames(property.PropertyType))}");
    return 0;
}

if (args.Length == 2 && args[0] == "--list-dialogue")
{
    var listedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    foreach (var topic in listedMod.DialogTopics.OrderBy(x => x.FormKey.ID))
    {
        Console.WriteLine($"DIAL {topic.FormKey} {topic.EditorID} responses={topic.Responses.Count}");
        foreach (var listedInfo in topic.Responses)
            Console.WriteLine($"  INFO {listedInfo.FormKey} {listedInfo.EditorID}");
    }
    return 0;
}

if (args.Length == 2 && args[0] == "--inspect-elsie")
{
    var elsie = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    foreach (var topic in elsie.DialogTopics.Where(t =>
        t.FormKey.ID == 0x0944BC || t.FormKey.ID == 0x040451 ||
        string.Equals(t.EditorID, "ELV_MQ_C2P_1", StringComparison.OrdinalIgnoreCase)))
    {
        Console.WriteLine($"TARGET DIAL {topic.FormKey} EDID={topic.EditorID} responses={topic.Responses.Count} quest={topic.Quest.FormKey} branch={topic.Branch.FormKey} subtype={topic.Subtype} category={topic.Category} priority={topic.Priority}");
        var index = 0;
        foreach (var rowInfo in topic.Responses)
        {
            Console.WriteLine($"  [{index++}] INFO {rowInfo.FormKey} EDID={rowInfo.EditorID ?? "<blank>"} prompt={rowInfo.Prompt ?? "<null>"} spoken={rowInfo.Responses.Count} conditions={rowInfo.Conditions.Count} links={rowInfo.LinkTo.Count} prev={rowInfo.PreviousDialog.FormKey} flags={rowInfo.Flags?.Flags}");
            foreach (var response in rowInfo.Responses)
                Console.WriteLine($"       SAY #{response.ResponseNumber}: {response.Text ?? "<null>"}");
        }
    }
    Console.WriteLine("BLANK/EMPTY INFOS:");
    foreach (var topic in elsie.DialogTopics)
    foreach (var emptyInfo in topic.Responses)
        if (emptyInfo.Responses.Count == 0)
            Console.WriteLine($"  DIAL {topic.FormKey} {topic.EditorID} -> INFO {emptyInfo.FormKey} EDID={emptyInfo.EditorID ?? "<blank>"} prompt={emptyInfo.Prompt ?? "<null>"} cond={emptyInfo.Conditions.Count} links={emptyInfo.LinkTo.Count} vmad={(emptyInfo.VirtualMachineAdapter is null ? "no" : "yes")} flags={emptyInfo.Flags?.Flags}");
    Console.WriteLine("BLOCKING/EXCLUSIVE BRANCHES:");
    foreach (var branch in elsie.DialogBranches.Where(b => (b.Flags ?? 0).HasFlag(DialogBranch.Flag.Blocking) || (b.Flags ?? 0).HasFlag(DialogBranch.Flag.Exclusive)))
        Console.WriteLine($"  DLBR {branch.FormKey} EDID={branch.EditorID} flags={branch.Flags} start={branch.StartingTopic.FormKey} quest={branch.Quest.FormKey}");
    foreach (var branch in elsie.DialogBranches.Where(b => b.FormKey.ID == 0x040450))
        Console.WriteLine($"MELONS DLBR {branch.FormKey} EDID={branch.EditorID} flags={branch.Flags} category={branch.Category} start={branch.StartingTopic.FormKey} quest={branch.Quest.FormKey}");
    Console.WriteLine("INCOMING LINKS TO EMPTY TOPICS:");
    foreach (var sourceTopic in elsie.DialogTopics)
    foreach (var linkedInfo in sourceTopic.Responses)
    foreach (var link in linkedInfo.LinkTo)
        if (link.FormKey.ID == 0x040451 || link.FormKey.ID == 0x0944BC)
            Console.WriteLine($"  {sourceTopic.FormKey} {sourceTopic.EditorID} / {linkedInfo.FormKey} prompt={linkedInfo.Prompt ?? "<null>"} -> {link.FormKey}");
    return 0;
}

if (args.Length == 2 && args[0] == "--inspect-elsie-vmad")
{
    var elsie = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    Console.WriteLine("MASTERS " + string.Join(',', elsie.ModHeader.MasterReferences.Select(m => m.Master)));
    foreach (var alias in elsie.Quests.Single(q => q.FormKey.ID == 0x09D64A).Aliases)
        Console.WriteLine($"MAKECOWS ALIAS id={alias.ID} name={alias.Name}");
    foreach (var quest in elsie.Quests)
    {
        var interesting = (quest.EditorID ?? "").Contains("QS", StringComparison.OrdinalIgnoreCase)
            || (quest.EditorID ?? "").Contains("Dialogue", StringComparison.OrdinalIgnoreCase)
            || quest.FormKey.ID == 0x06302B || quest.FormKey.ID == 0x06E7A6;
        if (!interesting && quest.VirtualMachineAdapter is null && !quest.Aliases.Any()) continue;
        var dump = DumpScripts(quest);
        if (!interesting && !dump.Contains("ELVPlayer", StringComparison.OrdinalIgnoreCase)
            && !dump.Contains("DiaGreets", StringComparison.OrdinalIgnoreCase)
            && !dump.Contains("QSCheck", StringComparison.OrdinalIgnoreCase)) continue;
        Console.WriteLine($"QUEST {quest.FormKey} EDID={quest.EditorID}");
        Console.Write(dump);
    }
    return 0;

    static string DumpScripts(object root)
    {
        var output = new System.Text.StringBuilder();
        var visited = new HashSet<object>(ReferenceEqualityComparer.Instance);
        Walk(root, "  ");
        return output.ToString();

        void Walk(object? current, string prefix)
        {
            if (current is null || current is string || !visited.Add(current)) return;
            if (current is ScriptEntry script)
            {
                output.AppendLine($"{prefix}SCRIPT {script.Name}");
                foreach (var property in script.Properties)
                {
                    var value = property is ScriptObjectProperty obj ? obj.Object.FormKey.ToString() : property.GetType().Name;
                    output.AppendLine($"{prefix}  {property.Name} = {value}");
                }
            }
            foreach (var property in current.GetType().GetProperties().Where(p => p.GetIndexParameters().Length == 0))
            {
                object? child;
                try { child = property.GetValue(current); } catch { continue; }
                if (child is System.Collections.IEnumerable items && child is not string)
                    foreach (var item in items) Walk(item, prefix + "  ");
                else if (child is not null && child.GetType().Namespace?.StartsWith("Mutagen.") == true)
                    Walk(child, prefix + "  ");
            }
        }
    }
}

if (args.Length == 3 && args[0] == "--build-elsie-fix")
{
    var source = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    var outputKey = ModKey.FromNameAndExtension(Path.GetFileName(args[2]));
    var patch = new SkyrimMod(outputKey, SkyrimRelease.SkyrimSE);
    patch.ModHeader.Author = "MME Extensions";
    patch.ModHeader.Description = "Compatibility fixes for Elsie LaVache 3.4. Requires the original CP_Elsie.esp.";
    foreach (var master in source.ModHeader.MasterReferences)
        patch.ModHeader.MasterReferences.Add(master.DeepCopy());
    patch.ModHeader.MasterReferences.Add(new MasterReference { Master = source.ModKey });

    var greeting = source.DialogTopics.Single(t => t.FormKey.ID == 0x0944BC).DeepCopy();
    var removed = greeting.Responses.RemoveAll(i => i.FormKey.ID == 0x12437E);
    if (removed != 1 || greeting.Responses.Count != 8)
        throw new InvalidDataException($"Expected to remove one empty greeting INFO and retain eight; removed={removed}, retained={greeting.Responses.Count}.");
    patch.DialogTopics.Add(greeting);

    var targetQuest = source.Quests.Single(q => q.FormKey.ID == 0x06302B).DeepCopy();
    var donorQuest = source.Quests.Single(q => q.FormKey.ID == 0x005E57);
    var targetScript = FindScripts(targetQuest).Single(s => s.Name.Equals("ELVPlayerAliasscript", StringComparison.OrdinalIgnoreCase));
    var donorScript = FindScripts(donorQuest).Single(s => s.Name.Equals("ELVPlayerAliasscript", StringComparison.OrdinalIgnoreCase));
    foreach (var property in donorScript.Properties)
        if (!targetScript.Properties.Any(p => p.Name.Equals(property.Name, StringComparison.OrdinalIgnoreCase)))
            targetScript.Properties.Add(property.DeepCopy());
    var expectedProperties = new[] { "ELV", "SexLab", "Stats", "QS", "PlayerRef", "CellTracker", "MC_PlayerRef", "MC_Elsie", "ELV_MakeCows" };
    var missingProperties = expectedProperties.Where(name => !targetScript.Properties.Any(p => p.Name.Equals(name, StringComparison.OrdinalIgnoreCase))).ToArray();
    if (missingProperties.Length != 0)
        throw new InvalidDataException("ELV_FemalePlayer remains missing properties: " + string.Join(", ", missingProperties));
    patch.Quests.Add(targetQuest);

    var trainingScene = source.Scenes.Single(s => s.FormKey.ID == 0x03F41A).DeepCopy();
    var trainingScript = FindScripts(trainingScene).Single(s => s.Name.Equals("ELV_TrainCanPers_milk", StringComparison.OrdinalIgnoreCase));
    trainingScript.Properties.RemoveAll(p => p.Name.Equals("Alias_Player", StringComparison.OrdinalIgnoreCase));
    patch.Scenes.Add(trainingScene);

    patch.WriteToBinary(args[2]);
    var verified = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    var verifiedGreeting = verified.DialogTopics.Single(t => t.FormKey.ID == 0x0944BC);
    if (verifiedGreeting.Responses.Count != 8 || verifiedGreeting.Responses.Any(i => i.FormKey.ID == 0x12437E))
        throw new InvalidDataException("Round-trip greeting verification failed.");
    var verifiedTarget = FindScripts(verified.Quests.Single(q => q.FormKey.ID == 0x06302B))
        .Single(s => s.Name.Equals("ELVPlayerAliasscript", StringComparison.OrdinalIgnoreCase));
    if (expectedProperties.Any(name => !verifiedTarget.Properties.Any(p => p.Name.Equals(name, StringComparison.OrdinalIgnoreCase))))
        throw new InvalidDataException("Round-trip ELV_FemalePlayer binding verification failed.");
    var verifiedTraining = FindScripts(verified.Scenes.Single(s => s.FormKey.ID == 0x03F41A))
        .Single(s => s.Name.Equals("ELV_TrainCanPers_milk", StringComparison.OrdinalIgnoreCase));
    if (verifiedTraining.Properties.Any(p => p.Name.Equals("Alias_Player", StringComparison.OrdinalIgnoreCase)))
        throw new InvalidDataException("Round-trip stale scene property verification failed.");
    Console.WriteLine("Built and round-trip verified Elsie LaVache 3.4 stability patch.");
    return 0;
}

static List<ScriptEntry> FindScripts(object root)
{
    var found = new List<ScriptEntry>();
    var visited = new HashSet<object>(ReferenceEqualityComparer.Instance);
    Walk(root);
    return found;

    void Walk(object? current)
    {
        if (current is null || current is string || !visited.Add(current)) return;
        if (current is ScriptEntry script) found.Add(script);
        foreach (var property in current.GetType().GetProperties().Where(p => p.GetIndexParameters().Length == 0))
        {
            object? child;
            try { child = property.GetValue(current); } catch { continue; }
            if (child is System.Collections.IEnumerable items && child is not string)
                foreach (var item in items) Walk(item);
            else if (child is not null && child.GetType().Namespace?.StartsWith("Mutagen.") == true)
                Walk(child);
        }
    }
}

if (args.Length == 3 && args[0] == "--add-trap-dialogue")
{
    var input = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    AddTrapArmorDialogue(input);
    input.WriteToBinary(args[2]);
    var verified = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    CheckTrapArmorDialogue(verified);
    Console.WriteLine("Added and round-trip verified timed trap armor service dialogue.");
    return 0;
}

if (args.Length == 3 && args[0] == "--add-dwemer-blacksmith-dialogue")
{
    var input = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    AddDwemerBlacksmithDialogue(input);
    input.WriteToBinary(args[2]);
    var verified = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    CheckDwemerBlacksmithDialogue(verified);
    Console.WriteLine("Added and round-trip verified Dwemer blacksmith attachment dialogue.");
    return 0;
}

if (args.Length == 3 && args[0] == "--add-milking-refit-dialogue")
{
    var input = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    AddMilkingRefitDialogue(input);
    input.WriteToBinary(args[2]);
    var verified = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    CheckMilkingRefitDialogue(verified);
    Console.WriteLine("Added and round-trip verified milking-equipment refit dialogue.");
    return 0;
}

if (args.Length == 3 && args[0] == "--add-follower-armor-rescue-dialogue")
{
    var input = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    AddFollowerArmorRescueDialogue(input);
    input.WriteToBinary(args[2], new Mutagen.Bethesda.Plugins.Binary.Parameters.BinaryWriteParameters
    {
        // This plugin intentionally retains HearthFires.esm even when the
        // currently decoded records do not expose a direct link. Removing it
        // renumbers every local FormID and breaks the established raw checks.
        MastersListContent = Mutagen.Bethesda.Plugins.Binary.Parameters.MastersListContentOption.NoCheck,
    });
    var verified = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    CheckFollowerArmorRescueDialogue(verified);
    Console.WriteLine("Added and round-trip verified follower armor rescue dialogue.");
    return 0;
}

if (args.Length == 3 && args[0] == "--repair-follower-armor-rescue-dialogue")
{
    var input = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    var followerRepairInfo = input.DialogTopics.Single(x => x.EditorID == "MMEExt_FollowerArmorRescueTopic")
        .Responses.Single(x => x.EditorID == "MMEExt_FollowerArmorRescue");
    if (input.DialogTopics.Any(t => t.EditorID == "MMEExt_VendorArmorHelp"))
        followerRepairInfo.Conditions.Clear();
    else
        BindFollowerArmorRescueConditions(followerRepairInfo);
    BindFollowerArmorRescueVmad(followerRepairInfo);
    input.WriteToBinary(args[2], new Mutagen.Bethesda.Plugins.Binary.Parameters.BinaryWriteParameters
    {
        MastersListContent = Mutagen.Bethesda.Plugins.Binary.Parameters.MastersListContentOption.NoCheck,
    });
    var verified = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    CheckFollowerArmorRescueDialogue(verified);
    Console.WriteLine("Repaired and round-trip verified follower armor rescue dialogue fragments.");
    return 0;
}

if (args.Length == 2 && args[0] == "--check-milking-refit-dialogue")
{
    var checkedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    CheckMilkingRefitDialogue(checkedMod);
    Console.WriteLine("Verified milking-equipment refit dialogue.");
    return 0;
}

if (args.Length == 2 && args[0] == "--check-follower-armor-rescue-dialogue")
{
    var checkedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    CheckFollowerArmorRescueDialogue(checkedMod);
    var state = checkedMod.Globals.Single(x => x.EditorID == "MMEExt_FollowerArmorRescueState");
    Console.WriteLine($"Verified follower armor rescue dialogue. State={state.FormKey}");
    return 0;
}

if (args.Length == 2 && args[0] == "--inspect-follower-armor-rescue-binding")
{
    var checkedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    var state = checkedMod.Globals.Single(x => x.EditorID == "MMEExt_FollowerArmorRescueState");
    var opening = checkedMod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var openingScript = opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue");
    Console.WriteLine($"State={state.FormKey}");
    foreach (var property in openingScript.Properties)
        Console.WriteLine($"Opening property={property.Name} type={property.GetType().Name} target={(property is ScriptObjectProperty allOp ? allOp.Object.FormKey.ToString() : "<non-object>")}");
    foreach (var property in openingScript.Properties.Where(x => x.Name == "MMEExt_FollowerArmorRescueState"))
        Console.WriteLine($"Property type={property.GetType().Name} target={(property is ScriptObjectProperty op ? op.Object.FormKey.ToString() : "<wrong type>")}");
    var followerInfoInspect = checkedMod.DialogTopics.Single(x => x.EditorID == "MMEExt_FollowerArmorRescueTopic")
        .Responses.Single(x => x.EditorID == "MMEExt_FollowerArmorRescue");
    var refitInfoInspect = checkedMod.DialogTopics.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefitTopic")
        .Responses.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefit");
    Console.WriteLine($"Follower flags={followerInfoInspect.Flags?.Flags}; refit flags={refitInfoInspect.Flags?.Flags}");
    Console.WriteLine($"Follower VMAD type={followerInfoInspect.VirtualMachineAdapter?.GetType().FullName}");
    if (followerInfoInspect.VirtualMachineAdapter is not null)
    {
        foreach (var script in followerInfoInspect.VirtualMachineAdapter.Scripts)
            Console.WriteLine($"  AttachedScript name={script.Name} flags={script.Flags} properties={script.Properties.Count}");
        foreach (var property in followerInfoInspect.VirtualMachineAdapter.GetType().GetProperties())
        {
            object? value;
            try { value = property.GetValue(followerInfoInspect.VirtualMachineAdapter); } catch { continue; }
            Console.WriteLine($"  {property.Name} type={property.PropertyType.FullName} value={value}");
            if (value is not null && value is not string)
                foreach (var nested in value.GetType().GetProperties())
                {
                    object? nestedValue;
                    try { nestedValue = nested.GetValue(value); } catch { continue; }
                    Console.WriteLine($"    {nested.Name} type={nested.PropertyType.FullName} value={nestedValue}");
                    if (nestedValue is not null && nestedValue is not string && nestedValue.GetType().Namespace?.StartsWith("Mutagen.") == true)
                        foreach (var leaf in nestedValue.GetType().GetProperties())
                        {
                            object? leafValue;
                            try { leafValue = leaf.GetValue(nestedValue); } catch { continue; }
                            Console.WriteLine($"      {leaf.Name} type={leaf.PropertyType.FullName} value={leafValue}");
                        }
                }
        }
    }
    return 0;
}

if (args.Length == 2 && args[0] == "--inspect-milking-refit-binding")
{
    var checkedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    var state = checkedMod.Globals.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefitState");
    var opening = checkedMod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var openingScript = opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue");
    foreach (var property in openingScript.Properties.Where(x => x.Name == "MMEExt_MilkingEquipmentRefitState"))
    {
        var target = property is ScriptObjectProperty objectProperty ? objectProperty.Object.FormKey.ToString() : "<wrong type>";
        Console.WriteLine($"State={state.FormKey} PropertyType={property.GetType().Name} Target={target}");
    }
    return 0;
}

if (args.Length == 2 && args[0] == "--check-dwemer-blacksmith-dialogue")
{
    var checkedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    CheckDwemerBlacksmithDialogue(checkedMod);
    Console.WriteLine("Verified Dwemer blacksmith attachment dialogue.");
    return 0;
}

if (args.Length == 2 && args[0] == "--check-trap-dialogue")
{
    var checkedMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    CheckTrapArmorDialogue(checkedMod);
    Console.WriteLine("Verified timed trap armor service dialogue.");
    return 0;
}

if (args.Length == 2 && args[0] == "--check-female")
{
    var checkMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    CheckFemaleOnly(checkMod, OStimNewMilkMaid);
    CheckFemaleOnly(checkMod, SexLabNewMilkMaid);
    Console.WriteLine("Verified both New Milk Maid INFOs: backend Global AND typed GetIsSex(Female) on Subject.");
    return 0;
}

if (args.Length == 3 && args[0] == "--repair-female")
{
    var repairMod = SkyrimMod.CreateFromBinary(args[1], SkyrimRelease.SkyrimSE);
    RepairFemaleOnly(repairMod, OStimNewMilkMaid);
    RepairFemaleOnly(repairMod, SexLabNewMilkMaid);
    repairMod.WriteToBinary(args[2]);

    var roundTrip = SkyrimMod.CreateFromBinary(args[2], SkyrimRelease.SkyrimSE);
    CheckFemaleOnly(roundTrip, OStimNewMilkMaid);
    CheckFemaleOnly(roundTrip, SexLabNewMilkMaid);
    Console.WriteLine("Repaired and round-trip verified both New Milk Maid INFOs.");
    return 0;
}

if (args.Length == 3 && args[0] == "--scan-opening")
{
    var dataDirectory = args[1];
    var pluginList = args[2];
    var target = FormKey.Factory("06544B:MilkModNEW.esp");
    foreach (var line in File.ReadLines(pluginList))
    {
        if (!line.StartsWith('*')) continue;
        var pluginName = line[1..].Trim();
        var pluginPath = Path.Combine(dataDirectory, pluginName);
        if (!File.Exists(pluginPath)) continue;
        try
        {
            var candidate = SkyrimMod.CreateFromBinary(pluginPath, SkyrimRelease.SkyrimSE)
                .DialogTopics.SelectMany(topic => topic.Responses)
                .FirstOrDefault(response => response.FormKey == target);
            if (candidate is not null)
            {
                Console.WriteLine($"{pluginName}: {candidate.FormKey} prompt={candidate.Prompt} flags={candidate.Flags?.Flags} conditions={candidate.Conditions.Count} links={candidate.LinkTo.Count}");
            }
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Could not inspect {pluginName}: {ex.Message}");
        }
    }
    return 0;
}

if (args.Length == 1)
{
    Console.WriteLine("Dialog response flag values:");
    foreach (var value in Enum.GetValues<DialogResponses.Flag>())
    {
        Console.WriteLine($"  {value}={(int)value}");
    }
    var inspectMod = SkyrimMod.CreateFromBinary(args[0], SkyrimRelease.SkyrimSE);
    foreach (var topic in inspectMod.DialogTopics)
    {
        var interestingTopic = (topic.EditorID ?? "").Contains("MilkMaid", StringComparison.OrdinalIgnoreCase)
            || (topic.EditorID ?? "").Contains("OStimBreastfeeding", StringComparison.OrdinalIgnoreCase);
        var interestingInfo = topic.Responses.Any(x => (x.EditorID ?? "").Contains("MilkMaid", StringComparison.OrdinalIgnoreCase)
            || (x.EditorID ?? "").Contains("OStimBreastfeeding", StringComparison.OrdinalIgnoreCase));
        var linksToInteresting = topic.Responses.Any(x => x.LinkTo.Any(l =>
            inspectMod.DialogTopics.FirstOrDefault(t => t.FormKey == l.FormKey) is { } linked
            && ((linked.EditorID ?? "").Contains("MilkMaid", StringComparison.OrdinalIgnoreCase)
                || (linked.EditorID ?? "").Contains("OStimBreastfeeding", StringComparison.OrdinalIgnoreCase))));
        if (!interestingTopic && !interestingInfo && !linksToInteresting) continue;

        Console.WriteLine($"DIAL {topic.FormKey} EDID={topic.EditorID} QUST={topic.Quest.FormKey} BRANCH={topic.Branch.FormKey} subtype={topic.Subtype} category={topic.Category} priority={topic.Priority} INFOs={topic.Responses.Count}");
        foreach (var response in topic.Responses)
        {
            Console.WriteLine($"  INFO {response.FormKey} EDID={response.EditorID} prompt={response.Prompt} flags={response.Flags?.Flags} conditions={response.Conditions.Count} links={response.LinkTo.Count}");
            foreach (var condition in response.Conditions)
            {
                Console.WriteLine($"    CTDA op={condition.CompareOperator} flags={condition.Flags} data={condition.Data}");
                if (condition.Data is GetGlobalValueConditionData globalData)
                {
                    Console.WriteLine($"      GLOBAL={globalData.Global}");
                    foreach (var property in globalData.Global.GetType().GetProperties())
                    {
                        if (property.GetIndexParameters().Length == 0)
                        {
                            object? value = null;
                            try { value = property.GetValue(globalData.Global); } catch { }
                            Console.WriteLine($"      GLOBALPROP {property.Name}={value}");
                        }
                    }
                }
                if ((response.EditorID ?? "").Contains("NewMilkMaid", StringComparison.OrdinalIgnoreCase))
                {
                    foreach (var property in condition.GetType().GetProperties())
                    {
                        if (property.GetIndexParameters().Length == 0)
                        {
                            object? value = null;
                            try { value = property.GetValue(condition); } catch { }
                            Console.WriteLine($"      PROP {property.Name}={value}");
                        }
                    }
                    foreach (var property in condition.Data.GetType().GetProperties())
                    {
                        if (property.GetIndexParameters().Length == 0)
                        {
                            object? value = null;
                            try { value = property.GetValue(condition.Data); } catch { }
                            Console.WriteLine($"      DATA {property.Name}={value}");
                        }
                    }
                }
            }
            foreach (var link in response.LinkTo)
            {
                var linked = inspectMod.DialogTopics.FirstOrDefault(t => t.FormKey == link.FormKey);
                Console.WriteLine($"    TCLT {link.FormKey} EDID={linked?.EditorID ?? "<external>"}");
            }
        }
    }
    return 0;
}

if (args.Length != 2)
{
    Console.Error.WriteLine("usage: repair <input.esp> <output.esp>");
    return 2;
}

var mod = SkyrimMod.CreateFromBinary(args[0], SkyrimRelease.SkyrimSE);
var info = mod.DialogTopics
    .SelectMany(topic => topic.Responses)
    .Single(x => x.EditorID == "MMEExt_NewMilkMaid");
var sexLabInfo = mod.DialogTopics
    .SelectMany(topic => topic.Responses)
    .Single(x => x.EditorID == "MMEExt_SexLabNewMilkMaid");
var sourceInfo = mod.DialogTopics
    .SelectMany(topic => topic.Responses)
    .Single(x => x.EditorID == "MMEExt_OStimBreastfeeding_NPCDrinks");

var globalCondition = info.Conditions.Single(x =>
    x.Data is GetGlobalValueConditionData);
var sourceGlobal = (GetGlobalValueConditionData)sourceInfo.Conditions.Single(x =>
    x.Data is GetGlobalValueConditionData).Data;
var targetGlobal = (GetGlobalValueConditionData)globalCondition.Data;
targetGlobal.Global = sourceGlobal.Global;

var sexLabGlobalCondition = sexLabInfo.Conditions.Single(x =>
    x.Data is GetGlobalValueConditionData);

info.Conditions.Clear();
info.Conditions.Add(globalCondition);
sexLabInfo.Conditions.Clear();
sexLabInfo.Conditions.Add(sexLabGlobalCondition);
mod.WriteToBinary(args[1]);
Console.WriteLine($"Repaired {info.FormKey} and {sexLabInfo.FormKey}: matching backend Global only.");
return 0;

static DialogResponses FindInfo(SkyrimMod mod, string editorId) => mod.DialogTopics
    .SelectMany(topic => topic.Responses)
    .Single(x => x.EditorID == editorId);

static void RepairFemaleOnly(SkyrimMod mod, string editorId)
{
    var info = FindInfo(mod, editorId);
    var backendCondition = info.Conditions.Single(x => x.Data is GetGlobalValueConditionData);
    info.Conditions.Clear();
    info.Conditions.Add(backendCondition);
    info.Conditions.Add(new ConditionFloat
    {
        CompareOperator = CompareOperator.EqualTo,
        ComparisonValue = 1.0f,
        Data = new GetIsSexConditionData
        {
            MaleFemaleGender = MaleFemaleGender.Female,
            RunOnType = Condition.RunOnType.Subject,
        },
    });
}

static void CheckFemaleOnly(SkyrimMod mod, string editorId)
{
    var info = FindInfo(mod, editorId);
    if (info.Conditions.Count != 2)
        throw new InvalidDataException($"{editorId}: expected exactly 2 conditions, found {info.Conditions.Count}.");
    if (info.Conditions[0].Data is not GetGlobalValueConditionData)
        throw new InvalidDataException($"{editorId}: first condition is not the backend Global gate.");
    if (info.Conditions[1] is not ConditionFloat sexCondition
        || sexCondition.Data is not GetIsSexConditionData sexData
        || sexCondition.CompareOperator != CompareOperator.EqualTo
        || Math.Abs(sexCondition.ComparisonValue - 1.0f) > 0.0001f
        || sexData.MaleFemaleGender != MaleFemaleGender.Female
        || sexData.RunOnType != Condition.RunOnType.Subject)
    {
        throw new InvalidDataException($"{editorId}: second condition is not GetIsSex(Female) == 1 on Subject; decoded as {info.Conditions[1].Data.GetType().Name}.");
    }
}

static void AddTrapArmorDialogue(SkyrimMod mod)
{
    const string stateId = "MMEExt_TrapArmorRemovalState";
    const string topicId = "MMEExt_TrapArmorRemovalTopic";
    const string infoId = "MMEExt_TrapArmorRemoval";
    const string prompt = "I'm stuck. Can you help get this off me?";
    const string answer = "Defeated by your own wardrobe? Hold still. I've got a remarkably gentle touch for someone who swings a hammer.";

    if (mod.Globals.Any(x => x.EditorID == stateId)
        || mod.DialogTopics.Any(x => x.EditorID == topicId)
        || mod.DialogTopics.SelectMany(x => x.Responses).Any(x => x.EditorID == infoId))
        throw new InvalidDataException("Trap armor dialogue records already exist; refusing to duplicate them.");

    var donorGlobal = mod.Globals.Single(x => x.EditorID == "MMEExt_MageParasiteArmorState");
    var state = new GlobalFloat(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE);
    mod.Globals.Add(state);
    state.EditorID = stateId;
    state.Data = 0.0f;
    state.FormVersion = donorGlobal.FormVersion;

    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var openingScript = opening.VirtualMachineAdapter!.Scripts
        .Single(x => x.Name == "MMEBlacksmithDialogue");
    var donorProperty = openingScript.Properties
        .Single(x => x.Name == "MMEExt_MageParasiteArmorState");
    var stateProperty = donorProperty.DeepCopy();
    stateProperty.Name = stateId;
    if (stateProperty is not ScriptObjectProperty objectProperty)
        throw new InvalidDataException("Dialogue state donor property is not an object property.");
    objectProperty.Object.SetTo(state.FormKey);
    openingScript.Properties.Add(stateProperty);

    var donorTopic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_MageRemoveParasiteArmorTopic");
    var topic = mod.DialogTopics.AddNew();
    topic.EditorID = topicId;
    topic.Name = prompt;
    topic.Quest = donorTopic.Quest;
    topic.Branch = donorTopic.Branch;
    topic.Subtype = donorTopic.Subtype;
    topic.SubtypeName = donorTopic.SubtypeName;
    topic.Category = donorTopic.Category;
    topic.Priority = donorTopic.Priority;
    topic.TopicFlags = donorTopic.TopicFlags;
    topic.FormVersion = donorTopic.FormVersion;

    var donorInfo = donorTopic.Responses.Single(x => x.EditorID == "MMEExt_MageRemoveParasiteArmor");
    var info = new DialogResponses(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE);
    topic.Responses.Add(info);
    info.EditorID = infoId;
    info.Prompt = prompt;
    info.Topic.SetTo(topic.FormKey);
    info.Flags = donorInfo.Flags?.DeepCopy();
    info.FavorLevel = donorInfo.FavorLevel;
    info.FormVersion = donorInfo.FormVersion;
    info.Responses.Add(donorInfo.Responses[0].DeepCopy());
    info.Responses[0].Text = answer;
    info.Conditions.Add(new ConditionFloat
    {
        CompareOperator = CompareOperator.EqualTo,
        ComparisonValue = 1.0f,
        Data = new GetGlobalValueConditionData
        {
            RunOnType = Condition.RunOnType.Subject,
        },
    });
    ((GetGlobalValueConditionData)info.Conditions[0].Data).Global.Link.SetTo(state.FormKey);
    info.VirtualMachineAdapter = donorInfo.VirtualMachineAdapter?.DeepCopy();
    if (info.VirtualMachineAdapter is null)
        throw new InvalidDataException("Donor INFO has no VMAD.");
    RenameVmadString(info.VirtualMachineAdapter, "Fragment_RemoveParasiteArmor", "Fragment_RemoveTimedTrapArmor");

    opening.LinkTo.Add(topic.FormKey);
}

// The shared menu checks the vendor once, before either rescue option appears.
static bool CheckRescueMenu(SkyrimMod mod, DialogResponses opening, DialogResponses info)
{
    var parent = mod.DialogTopics.SingleOrDefault(t => t.EditorID == "MMEExt_VendorArmorHelp");
    if (parent is null) return false;
    var menu = parent.Responses.Single();
    var self = mod.DialogTopics.Single(t => t.EditorID == "MMEExt_TrapArmorRemovalTopic").FormKey;
    var group = mod.DialogTopics.Single(t => t.EditorID == "MMEExt_FollowerArmorRescueTopic").FormKey;
    if (opening.LinkTo.Count(l => l.FormKey == parent.FormKey) != 1
        || opening.LinkTo.Any(l => l.FormKey == self || l.FormKey == group)
        || !menu.LinkTo.Select(l => l.FormKey).SequenceEqual(new[] { self, group })
        || menu.Conditions.Count != 5 || info.Conditions.Count != 1
        || info.Conditions[0] is not ConditionFloat { ComparisonValue: 1, Data: GetInFactionConditionData smith }
        || smith.Faction.Link.FormKey != FormKey.Factory("05091D:Skyrim.esm"))
        throw new InvalidDataException("Check the shared vendor menu, its conditions and both rescue choices.");
    return true;
}

static void CheckTrapArmorDialogue(SkyrimMod mod)
{
    var state = mod.Globals.Single(x => x.EditorID == "MMEExt_TrapArmorRemovalState");
    var topic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_TrapArmorRemovalTopic");
    var info = topic.Responses.Single(x => x.EditorID == "MMEExt_TrapArmorRemoval");
    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    if (!CheckRescueMenu(mod, opening, info))
    {
        if (!opening.LinkTo.Any(x => x.FormKey == topic.FormKey))
            throw new InvalidDataException("Opening INFO does not link to trap armor topic.");
        if (info.Conditions.Count != 1
            || info.Conditions[0] is not ConditionFloat condition
            || condition.Data is not GetGlobalValueConditionData global
            || global.Global.Link.FormKey != state.FormKey)
            throw new InvalidDataException("Trap armor INFO global gate is malformed.");
    }
    if (!opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue")
        .Properties.Any(x => x.Name == "MMEExt_TrapArmorRemovalState"))
        throw new InvalidDataException("Opening INFO is missing the trap armor state property.");
    if (!ContainsVmadString(info.VirtualMachineAdapter!, "Fragment_RemoveTimedTrapArmor"))
        throw new InvalidDataException("Trap armor INFO is missing its release fragment.");
}

static void AddDwemerBlacksmithDialogue(SkyrimMod mod)
{
    const string stateId = "MMEExt_DwemerBlacksmithArmorState";
    if (mod.Globals.Any(x => x.EditorID == stateId))
        throw new InvalidDataException("Dwemer blacksmith dialogue already exists; refusing to duplicate it.");

    var donorGlobal = mod.Globals.Single(x => x.EditorID == "MMEExt_MageParasiteArmorState");
    var state = new GlobalFloat(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE)
    {
        EditorID = stateId,
        Data = 0.0f,
        FormVersion = donorGlobal.FormVersion,
    };
    mod.Globals.Add(state);

    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var openingScript = opening.VirtualMachineAdapter!.Scripts
        .Single(x => x.Name == "MMEBlacksmithDialogue");
    var donorProperty = openingScript.Properties
        .Single(x => x.Name == "MMEExt_MageParasiteArmorState");
    var stateProperty = donorProperty.DeepCopy();
    stateProperty.Name = stateId;
    if (stateProperty is not ScriptObjectProperty objectProperty)
        throw new InvalidDataException("Dialogue state donor property is not an object property.");
    objectProperty.Object.SetTo(state.FormKey);
    openingScript.Properties.Add(stateProperty);

    var donorTopic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_MageRemoveParasiteArmorTopic");
    var donorInfo = donorTopic.Responses.Single(x => x.EditorID == "MMEExt_MageRemoveParasiteArmor");
    AddChoice("MMEExt_DwemerBlacksmithInstallTopic", "MMEExt_DwemerBlacksmithInstall",
        "I want a kinky milking attachment fitted inside my armor. Something that'll tease me until I scream.",
        "Damn, girl! Finally, a customer with ambition. I've got just the contraption for you.",
        1.0f, "Fragment_InstallDwemerAttachment");
    AddChoice("MMEExt_DwemerBlacksmithRemoveTopic", "MMEExt_DwemerBlacksmithRemove",
        "Remember that kinky milking contraption? I've reconsidered my ambitions.",
        "Ha! I was wondering when you'd be back. Hold still, I'll save it for the next brave volunteer.",
        2.0f, "Fragment_RemoveDwemerAttachment");

    void AddChoice(string topicId, string infoId, string prompt, string answer, float stateValue, string fragment)
    {
        var topic = mod.DialogTopics.AddNew();
        topic.EditorID = topicId;
        topic.Name = prompt;
        topic.Quest = donorTopic.Quest;
        topic.Branch = donorTopic.Branch;
        topic.Subtype = donorTopic.Subtype;
        topic.SubtypeName = donorTopic.SubtypeName;
        topic.Category = donorTopic.Category;
        topic.Priority = donorTopic.Priority;
        topic.TopicFlags = donorTopic.TopicFlags;
        topic.FormVersion = donorTopic.FormVersion;

        var info = new DialogResponses(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE)
        {
            EditorID = infoId,
            Prompt = prompt,
            Flags = donorInfo.Flags?.DeepCopy(),
            FavorLevel = donorInfo.FavorLevel,
            FormVersion = donorInfo.FormVersion,
        };
        topic.Responses.Add(info);
        info.Topic.SetTo(topic.FormKey);
        info.Responses.Add(donorInfo.Responses[0].DeepCopy());
        info.Responses[0].Text = answer;
        info.Conditions.Add(new ConditionFloat
        {
            CompareOperator = CompareOperator.EqualTo,
            ComparisonValue = stateValue,
            Data = new GetGlobalValueConditionData { RunOnType = Condition.RunOnType.Subject },
        });
        ((GetGlobalValueConditionData)info.Conditions[0].Data).Global.Link.SetTo(state.FormKey);
        info.VirtualMachineAdapter = donorInfo.VirtualMachineAdapter?.DeepCopy();
        if (info.VirtualMachineAdapter is null)
            throw new InvalidDataException("Donor INFO has no VMAD.");
        RenameVmadString(info.VirtualMachineAdapter, "Fragment_RemoveParasiteArmor", fragment);
        opening.LinkTo.Add(topic.FormKey);
    }
}

static void CheckDwemerBlacksmithDialogue(SkyrimMod mod)
{
    var state = mod.Globals.Single(x => x.EditorID == "MMEExt_DwemerBlacksmithArmorState");
    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    CheckChoice("MMEExt_DwemerBlacksmithInstallTopic", "MMEExt_DwemerBlacksmithInstall", 1.0f, "Fragment_InstallDwemerAttachment");
    CheckChoice("MMEExt_DwemerBlacksmithRemoveTopic", "MMEExt_DwemerBlacksmithRemove", 2.0f, "Fragment_RemoveDwemerAttachment");
    if (!opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue")
        .Properties.Any(x => x.Name == "MMEExt_DwemerBlacksmithArmorState"))
        throw new InvalidDataException("Opening INFO is missing the Dwemer blacksmith state property.");

    void CheckChoice(string topicId, string infoId, float expectedValue, string fragment)
    {
        var topic = mod.DialogTopics.Single(x => x.EditorID == topicId);
        var info = topic.Responses.Single(x => x.EditorID == infoId);
        if (!opening.LinkTo.Any(x => x.FormKey == topic.FormKey))
            throw new InvalidDataException($"Opening INFO does not link to {topicId}.");
        if (info.Conditions.Count != 1
            || info.Conditions[0] is not ConditionFloat condition
            || Math.Abs(condition.ComparisonValue - expectedValue) > 0.0001f
            || condition.Data is not GetGlobalValueConditionData global
            || global.Global.Link.FormKey != state.FormKey)
            throw new InvalidDataException($"{infoId} global gate is malformed.");
        if (!ContainsVmadString(info.VirtualMachineAdapter!, fragment))
            throw new InvalidDataException($"{infoId} is missing {fragment}.");
    }
}

static void AddMilkingRefitDialogue(SkyrimMod mod)
{
    const string stateId = "MMEExt_MilkingEquipmentRefitState";
    const string topicId = "MMEExt_MilkingEquipmentRefitTopic";
    const string infoId = "MMEExt_MilkingEquipmentRefit";
    const string prompt = "My tits are getting too big for my milking equipment. Can you refit it?";
    const string answer = "Sure thing. Hold still, I'll give the girls a little more room to breathe.";

    if (mod.Globals.Any(x => x.EditorID == stateId)
        || mod.DialogTopics.Any(x => x.EditorID == topicId)
        || mod.DialogTopics.SelectMany(x => x.Responses).Any(x => x.EditorID == infoId))
        throw new InvalidDataException("Milking refit dialogue already exists; refusing to duplicate it.");

    var donorGlobal = mod.Globals.Single(x => x.EditorID == "MMEExt_TrapArmorRemovalState");
    var state = new GlobalFloat(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE)
    {
        EditorID = stateId,
        Data = 0.0f,
        FormVersion = donorGlobal.FormVersion,
    };
    mod.Globals.Add(state);

    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var openingScript = opening.VirtualMachineAdapter!.Scripts
        .Single(x => x.Name == "MMEBlacksmithDialogue");
    var donorProperty = openingScript.Properties.Single(x => x.Name == "MMEExt_TrapArmorRemovalState");
    var stateProperty = donorProperty.DeepCopy();
    stateProperty.Name = stateId;
    if (stateProperty is not ScriptObjectProperty objectProperty)
        throw new InvalidDataException("Dialogue state donor property is not an object property.");
    objectProperty.Object.SetTo(state.FormKey);
    openingScript.Properties.Add(stateProperty);

    var donorTopic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_TrapArmorRemovalTopic");
    var donorInfo = donorTopic.Responses.Single(x => x.EditorID == "MMEExt_TrapArmorRemoval");
    var topic = mod.DialogTopics.AddNew();
    topic.EditorID = topicId;
    topic.Name = prompt;
    topic.Quest = donorTopic.Quest;
    topic.Branch = donorTopic.Branch;
    topic.Subtype = donorTopic.Subtype;
    topic.SubtypeName = donorTopic.SubtypeName;
    topic.Category = donorTopic.Category;
    topic.Priority = donorTopic.Priority;
    topic.TopicFlags = donorTopic.TopicFlags;
    topic.FormVersion = donorTopic.FormVersion;

    var info = new DialogResponses(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE)
    {
        EditorID = infoId,
        Prompt = prompt,
        Flags = donorInfo.Flags?.DeepCopy(),
        FavorLevel = donorInfo.FavorLevel,
        FormVersion = donorInfo.FormVersion,
    };
    topic.Responses.Add(info);
    info.Topic.SetTo(topic.FormKey);
    info.Responses.Add(donorInfo.Responses[0].DeepCopy());
    info.Responses[0].Text = answer;
    info.Conditions.Add(new ConditionFloat
    {
        CompareOperator = CompareOperator.EqualTo,
        ComparisonValue = 1.0f,
        Data = new GetGlobalValueConditionData { RunOnType = Condition.RunOnType.Subject },
    });
    ((GetGlobalValueConditionData)info.Conditions[0].Data).Global.Link.SetTo(state.FormKey);
    info.VirtualMachineAdapter = donorInfo.VirtualMachineAdapter?.DeepCopy();
    if (info.VirtualMachineAdapter is null)
        throw new InvalidDataException("Donor INFO has no VMAD.");
    RenameVmadString(info.VirtualMachineAdapter, "Fragment_RemoveTimedTrapArmor", "Fragment_RefitMilkingEquipment");
    opening.LinkTo.Add(topic.FormKey);
}

static void CheckMilkingRefitDialogue(SkyrimMod mod)
{
    var state = mod.Globals.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefitState");
    var topic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefitTopic");
    var info = topic.Responses.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefit");
    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    if (!opening.LinkTo.Any(x => x.FormKey == topic.FormKey))
        throw new InvalidDataException("Opening INFO does not link to milking refit topic.");
    if (info.Conditions.Count != 1
        || info.Conditions[0] is not ConditionFloat condition
        || condition.Data is not GetGlobalValueConditionData global
        || global.Global.Link.FormKey != state.FormKey)
        throw new InvalidDataException("Milking refit INFO global gate is malformed.");
    var openingScript = opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue");
    var stateProperties = openingScript.Properties
        .Where(x => x.Name == "MMEExt_MilkingEquipmentRefitState")
        .ToArray();
    if (stateProperties.Length != 1
        || stateProperties[0] is not ScriptObjectProperty stateProperty
        || stateProperty.Object.FormKey != state.FormKey)
        throw new InvalidDataException("Opening INFO milking refit state property is missing, unbound, duplicated, or points to the wrong Global.");
    if (!ContainsVmadString(info.VirtualMachineAdapter!, "Fragment_RefitMilkingEquipment"))
        throw new InvalidDataException("Milking refit INFO is missing its completion fragment.");
}

static void AddFollowerArmorRescueDialogue(SkyrimMod mod)
{
    const string stateId = "MMEExt_FollowerArmorRescueState";
    const string topicId = "MMEExt_FollowerArmorRescueTopic";
    const string infoId = "MMEExt_FollowerArmorRescue";
    const string prompt = "Someone traveling with me had a rather embarrassing armor accident. Could you help?";
    const string answer = "An accident, naturally. The armor looks smitten, your friends look suspiciously delighted, and somehow I'm the one expected to separate them. Bring them over.";

    if (mod.Globals.Any(x => x.EditorID == stateId)
        || mod.DialogTopics.Any(x => x.EditorID == topicId)
        || mod.DialogTopics.SelectMany(x => x.Responses).Any(x => x.EditorID == infoId))
        throw new InvalidDataException("Follower armor rescue dialogue already exists; refusing to duplicate it.");

    var donorGlobal = mod.Globals.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefitState");
    var state = new GlobalFloat(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE)
    {
        EditorID = stateId,
        Data = 0.0f,
        FormVersion = donorGlobal.FormVersion,
    };
    mod.Globals.Add(state);

    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var openingScript = opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue");
    var donorProperty = openingScript.Properties.Single(x => x.Name == "MMEExt_MilkingEquipmentRefitState");
    var stateProperty = donorProperty.DeepCopy();
    stateProperty.Name = stateId;
    if (stateProperty is not ScriptObjectProperty objectProperty)
        throw new InvalidDataException("Dialogue state donor property is not an object property.");
    objectProperty.Object.SetTo(state.FormKey);
    openingScript.Properties.Add(stateProperty);

    var donorTopic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefitTopic");
    var donorInfo = donorTopic.Responses.Single(x => x.EditorID == "MMEExt_MilkingEquipmentRefit");
    var topic = mod.DialogTopics.AddNew();
    topic.EditorID = topicId;
    topic.Name = prompt;
    topic.Quest = donorTopic.Quest;
    topic.Branch = donorTopic.Branch;
    topic.Subtype = donorTopic.Subtype;
    topic.SubtypeName = donorTopic.SubtypeName;
    topic.Category = donorTopic.Category;
    topic.Priority = donorTopic.Priority;
    topic.TopicFlags = donorTopic.TopicFlags;
    topic.FormVersion = donorTopic.FormVersion;

    var info = new DialogResponses(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE)
    {
        EditorID = infoId,
        Prompt = prompt,
        Flags = donorInfo.Flags?.DeepCopy(),
        FavorLevel = donorInfo.FavorLevel,
        FormVersion = donorInfo.FormVersion,
    };
    topic.Responses.Add(info);
    info.Topic.SetTo(topic.FormKey);
    info.Responses.Add(donorInfo.Responses[0].DeepCopy());
    info.Responses[0].Text = answer;
    BindFollowerArmorRescueConditions(info);
    info.VirtualMachineAdapter = donorInfo.VirtualMachineAdapter?.DeepCopy();
    if (info.VirtualMachineAdapter is null)
        throw new InvalidDataException("Donor INFO has no VMAD.");
    BindFollowerArmorRescueVmad(info);
    opening.LinkTo.Add(topic.FormKey);
}

static void CheckFollowerArmorRescueDialogue(SkyrimMod mod)
{
    var state = mod.Globals.Single(x => x.EditorID == "MMEExt_FollowerArmorRescueState");
    var topic = mod.DialogTopics.Single(x => x.EditorID == "MMEExt_FollowerArmorRescueTopic");
    var info = topic.Responses.Single(x => x.EditorID == "MMEExt_FollowerArmorRescue");
    var opening = mod.DialogTopics.SelectMany(x => x.Responses)
        .Single(x => x.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
    var shared = CheckRescueMenu(mod, opening, info);
    if (!shared)
    {
        if (!opening.LinkTo.Any(x => x.FormKey == topic.FormKey))
            throw new InvalidDataException("Opening INFO does not link to follower armor rescue topic.");
        var expectedFactions = new[]
        {
            FormKey.Factory("05091D:Skyrim.esm"),
            FormKey.Factory("051596:Skyrim.esm"),
        };
        if (info.Conditions.Count != expectedFactions.Length)
            throw new InvalidDataException("Follower armor rescue INFO must have exactly the merchant-blacksmith conditions.");
        for (var index = 0; index < expectedFactions.Length; index++)
        {
            if (info.Conditions[index] is not ConditionFloat condition
                || condition.CompareOperator != CompareOperator.EqualTo
                || Math.Abs(condition.ComparisonValue - 1.0f) > 0.0001f
                || condition.Data is not GetInFactionConditionData faction
                || faction.RunOnType != Condition.RunOnType.Subject
                || faction.Faction.Link.FormKey != expectedFactions[index])
                throw new InvalidDataException($"Follower armor rescue INFO merchant-blacksmith condition {index} is malformed.");
        }
    }
    var openingScript = opening.VirtualMachineAdapter!.Scripts.Single(x => x.Name == "MMEBlacksmithDialogue");
    var stateProperties = openingScript.Properties.Where(x => x.Name == "MMEExt_FollowerArmorRescueState").ToArray();
    if (stateProperties.Length != 1
        || stateProperties[0] is not ScriptObjectProperty stateProperty
        || stateProperty.Object.FormKey != state.FormKey)
        throw new InvalidDataException("Opening INFO follower rescue state property is missing, unbound, duplicated, or points to the wrong Global.");
    var fragments = info.VirtualMachineAdapter?.ScriptFragments
        ?? throw new InvalidDataException("Follower armor rescue INFO has no script fragments.");
    if (info.VirtualMachineAdapter.Scripts.Count != 1
        || info.VirtualMachineAdapter.Scripts[0].Name != "TIF_MMEExtFollowerArmorRescue"
        || info.VirtualMachineAdapter.Scripts[0].Properties.Count != 0)
        throw new InvalidDataException("Follower armor rescue INFO is not isolated on its dedicated TIF script.");
    if (fragments.FileName != "TIF_MMEExtFollowerArmorRescue"
        || fragments.OnBegin?.ScriptName != "TIF_MMEExtFollowerArmorRescue"
        || fragments.OnBegin.FragmentName != "Fragment_RescueFollowerArmor")
        throw new InvalidDataException("Follower armor rescue INFO has the wrong begin fragment.");
    if (fragments.OnEnd?.ScriptName != "TIF_MMEExtFollowerArmorRescue"
        || fragments.OnEnd.FragmentName != "Fragment_RescueFollowerArmorCompleted")
        throw new InvalidDataException("Follower armor rescue INFO is missing its end-fragment fallback.");
    var prompt = shared ? "My followers'. Could you get them out of those clingy things?"
        : "Someone traveling with me had a rather embarrassing armor accident. Could you help?";
    var answer = shared ? "Line them up. I've been getting people out of tight situations for years."
        : "An accident, naturally. The armor looks smitten, your friends look suspiciously delighted, and somehow I'm the one expected to separate them. Bring them over.";
    if (info.Prompt != prompt || info.Responses.Count != 1 || info.Responses[0].Text != answer)
        throw new InvalidDataException("Follower armor rescue dialogue text changed unexpectedly.");
}

static void BindFollowerArmorRescueVmad(DialogResponses info)
{
    var adapter = info.VirtualMachineAdapter
        ?? throw new InvalidDataException("Follower armor rescue INFO has no VMAD adapter.");
    if (adapter.Scripts.Count < 1)
        throw new InvalidDataException("Follower armor rescue INFO has no donor script entry.");
    var fragments = adapter.ScriptFragments
        ?? throw new InvalidDataException("Follower armor rescue INFO has no script fragments.");
    if (fragments.OnBegin is null || fragments.OnEnd is null)
        throw new InvalidDataException("Follower armor rescue needs both dialogue fragments.");
    var dedicated = adapter.Scripts[0].DeepCopy();
    dedicated.Name = "TIF_MMEExtFollowerArmorRescue";
    dedicated.Properties.Clear();
    adapter.Scripts.Clear();
    adapter.Scripts.Add(dedicated);
    fragments.FileName = "TIF_MMEExtFollowerArmorRescue";
    fragments.OnBegin.ScriptName = "TIF_MMEExtFollowerArmorRescue";
    fragments.OnBegin.FragmentName = "Fragment_RescueFollowerArmor";
    fragments.OnEnd.ScriptName = "TIF_MMEExtFollowerArmorRescue";
    fragments.OnEnd.FragmentName = "Fragment_RescueFollowerArmorCompleted";
}

static void BindFollowerArmorRescueConditions(DialogResponses info)
{
    info.Conditions.Clear();
    foreach (var factionKey in new[]
    {
        FormKey.Factory("05091D:Skyrim.esm"),
        FormKey.Factory("051596:Skyrim.esm"),
    })
    {
        var data = new GetInFactionConditionData
        {
            RunOnType = Condition.RunOnType.Subject,
        };
        data.Faction.Link.SetTo(factionKey);
        info.Conditions.Add(new ConditionFloat
        {
            CompareOperator = CompareOperator.EqualTo,
            ComparisonValue = 1.0f,
            Data = data,
        });
    }
}

static void RenameVmadString(object value, string oldValue, string newValue)
{
    var visited = new HashSet<object>(ReferenceEqualityComparer.Instance);
    Walk(value);
    void Walk(object? current)
    {
        if (current is null || current is string || !visited.Add(current)) return;
        foreach (var property in current.GetType().GetProperties().Where(x => x.GetIndexParameters().Length == 0))
        {
            object? child;
            try { child = property.GetValue(current); } catch { continue; }
            if (property.PropertyType == typeof(string) && property.CanWrite && Equals(child, oldValue))
                property.SetValue(current, newValue);
            else if (child is System.Collections.IEnumerable items)
                foreach (var item in items) Walk(item);
            else if (child is not null && child.GetType().Namespace?.StartsWith("Mutagen.") == true)
                Walk(child);
        }
    }
}

static bool ContainsVmadString(object value, string wanted)
{
    var found = false;
    var visited = new HashSet<object>(ReferenceEqualityComparer.Instance);
    Walk(value);
    return found;
    void Walk(object? current)
    {
        if (found || current is null || !visited.Add(current)) return;
        if (current is string text) { found = text == wanted; return; }
        foreach (var property in current.GetType().GetProperties().Where(x => x.GetIndexParameters().Length == 0))
        {
            object? child;
            try { child = property.GetValue(current); } catch { continue; }
            if (child is System.Collections.IEnumerable items && child is not string)
                foreach (var item in items) Walk(item);
            else if (child is not null && (child is string || child.GetType().Namespace?.StartsWith("Mutagen.") == true))
                Walk(child);
        }
    }
}
