using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;

const int count = 10;
const string file = "MME Extensions - Followers.esp";
var output = Path.GetFullPath(args.Single());
Directory.CreateDirectory(Path.Combine(output, "SEQ"));
var path = Path.Combine(output, file);
var mod = new SkyrimMod(ModKey.FromNameAndExtension(file), SkyrimRelease.SkyrimSE);
mod.ModHeader.Flags |= SkyrimModHeader.HeaderFlag.Small;
var player = FormKey.Factory("000014:Skyrim.esm");
var current = FormKey.Factory("05C84E:Skyrim.esm");
var quest = new Quest(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
    EditorID = "MMEExt_ActorManager", Name = "Milk Maid Followers",
    Flags = Quest.Flag.StartGameEnabled, Priority = 45,
    NextAliasID = count + 1, QuestFormVersion = 46,
    VirtualMachineAdapter = new QuestAdapter { Version = 5, ObjectFormat = 2, ExtraBindDataVersion = 2 }
};
mod.Quests.Add(quest);
var manager = new ScriptEntry { Name = "MMEActorManager" };
quest.VirtualMachineAdapter.Scripts.Add(manager);
manager.Properties.Add(new ScriptObjectProperty {
    Name = "Controller", Flags = ScriptProperty.Flag.Edited,
    Object = new FormLink<ISkyrimMajorRecordGetter>(FormKey.Factory("000800:MMEAlert.esp")), Alias = -1
});
var controls = Gate("MMEExt_FollowerControlsEnabled");
var movement = Gate("MMEExt_FollowerMovement");
quest.Aliases.Add(new QuestAlias { ID = 0, Name = "Player", Type = QuestAlias.TypeEnum.Reference,
    ForcedReference = new FormLinkNullable<IPlacedGetter>(player) });
Bind(0, "MMEActorManagerPlayerAlias");

GlobalShort Gate(string name) {
    var gate = new GlobalShort(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) { EditorID = name, Data = 0 };
    mod.Globals.Add(gate);
    return gate;
}
void Bind(int id, string script) {
    var alias = new QuestFragmentAlias { Version = 5, ObjectFormat = 2,
        Property = new ScriptObjectProperty {
            Object = new FormLink<ISkyrimMajorRecordGetter>(quest.FormKey), Alias = (short)id
        }
    };
    alias.Scripts.Add(new ScriptEntry { Name = script });
    quest.VirtualMachineAdapter.Aliases.Add(alias);
}
ConditionFloat Enabled(GlobalShort gate) {
    var data = new GetGlobalValueConditionData();
    data.Global.Link.SetTo(gate.FormKey);
    return new ConditionFloat { ComparisonValue = 1, Data = data };
}
ConditionFloat Member(FormKey key, int value) {
    var data = new GetInFactionConditionData();
    data.Faction.Link.SetTo(key);
    return new ConditionFloat { ComparisonValue = value, Data = data };
}

for (int i = 1; i <= count; i++) {
    string suffix = i.ToString("D2");
    var gate = Gate("MMEExt_FollowAllowed" + suffix);
    var follow = new Package(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
        EditorID = "MMEExt_FollowPlayer" + suffix,
        PackageTemplate = new FormLink<IPackageGetter>(FormKey.Factory("019B2C:Skyrim.esm")),
        DataInputVersion = 4, Type = Package.Types.Package,
        ScheduleMonth = -1, ScheduleHour = -1, ScheduleMinute = -1, ScheduleDayOfWeek = Package.DayOfWeek.Any,
        Flags = Package.Flag.AllowSwimming, PreferredSpeed = Package.Speed.Run,
        InteruptFlags = Package.InterruptFlag.HellosToPlayer | Package.InterruptFlag.ReactionToPlayerActions
    };
    var target = new PackageTargetSpecificReference();
    target.Reference.SetTo(player);
    follow.Data.Add(0, new PackageDataTarget { Type = PackageDataTarget.Types.SingleRef, Target = target });
    follow.Data.Add(1, new PackageDataFloat { Data = 180 });
    follow.Data.Add(2, new PackageDataFloat { Data = 400 });
    follow.Data.Add(4, new PackageDataBool { Data = true });
    follow.Data.Add(6, new PackageDataBool { Data = false });
    follow.Data.Add(8, new PackageDataBool { Data = false });
    follow.Conditions.Add(Enabled(movement));
    follow.Conditions.Add(Enabled(gate));
    follow.Conditions.Add(Member(current, 0));
    follow.Conditions.Add(new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = 0 });
    mod.Packages.Add(follow);
    var slot = new QuestAlias {
        ID = (uint)i, Name = "MMEExt_ManagedActor" + suffix, Type = QuestAlias.TypeEnum.Reference,
        Flags = QuestAlias.Flag.Optional | QuestAlias.Flag.AllowReserved
    };
    slot.PackageData.Add(new FormLink<IPackageGetter>(follow.FormKey));
    quest.Aliases.Add(slot);
    Bind(i, "MMEManagedActorAlias");
}
Dialogue(false, "Follow me on a milky adventure!", "Lead the way. I'll bring the milk.");
Dialogue(true, "That's enough adventuring. You're free to go.", "Finally! These tits need a rest.");

void Dialogue(bool dismiss, string prompt, string reply) {
    string action = dismiss ? "Dismiss" : "Invite";
    string name = "MMEExt_Follower" + action;
    var branch = new DialogBranch(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
        EditorID = name + "Branch", Flags = DialogBranch.Flag.TopLevel, Quest = new FormLink<IQuestGetter>(quest.FormKey)
    };
    var topic = new DialogTopic(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
        EditorID = name, Name = prompt, Priority = 55, SubtypeName = new RecordType("CUST"),
        Category = DialogTopic.CategoryEnum.Topic, Subtype = DialogTopic.SubtypeEnum.Custom,
        Branch = new FormLinkNullable<IDialogBranchGetter>(branch.FormKey),
        Quest = new FormLinkNullable<IQuestGetter>(quest.FormKey)
    };
    branch.StartingTopic.SetTo(topic.FormKey);
    mod.DialogBranches.Add(branch);
    const string script = "TIF_MMEExtFollower";
    var info = new DialogResponses(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
        EditorID = name + "Reply", PreviousDialog = new FormLinkNullable<IDialogResponsesGetter>(),
        FavorLevel = FavorLevel.None,
        Flags = new DialogResponseFlags { Flags = DialogResponses.Flag.Goodbye | DialogResponses.Flag.ForceSubtitle },
        VirtualMachineAdapter = new DialogResponsesAdapter { Version = 5, ObjectFormat = 2,
            ScriptFragments = new ScriptFragments { FileName = script, ExtraBindDataVersion = 2,
                OnBegin = new ScriptFragment { ScriptName = script, FragmentName = "Fragment_" + action, ExtraBindDataVersion = 1 }
            }
        }
    };
    info.VirtualMachineAdapter.Scripts.Add(new ScriptEntry { Name = script });
    info.Responses.Add(new DialogResponse { Text = reply, ResponseNumber = 1, Emotion = Emotion.Happy, EmotionValue = 30 });
    info.Conditions.Add(Enabled(controls));
    info.Conditions.Add(new ConditionFloat { Data = new IsChildConditionData(), ComparisonValue = 0 });
    if (!dismiss) {
        info.Conditions.Add(Member(FormKey.Factory("04D53B:MilkModNEW.esp"), 1));
        info.Conditions.Add(Member(current, 0));
        info.Conditions.Add(new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = 0 });
        info.Conditions.Add(new ConditionFloat { Data = new GetSittingConditionData(), ComparisonValue = 0 });
        info.Conditions.Add(new ConditionFloat { Data = new GetSleepingConditionData(), ComparisonValue = 0 });
    }
    // Invite requires all ten misses. Dismiss needs any one matching slot.
    for (int i = 1; i <= count; i++) {
        info.Conditions.Add(new ConditionFloat {
            Data = new GetIsAliasRefConditionData { ReferenceAliasIndex = i },
            ComparisonValue = dismiss ? 1 : 0, Flags = dismiss && i < count ? Condition.Flag.OR : 0
        });
    }
    topic.Responses.Add(info);
    mod.DialogTopics.Add(topic);
}
mod.WriteToBinary(path);
var check = SkyrimMod.CreateFromBinary(path, SkyrimRelease.SkyrimSE);
var q = check.Quests.Single();
if (!check.ModHeader.Flags.HasFlag(SkyrimModHeader.HeaderFlag.Small)
    || check.EnumerateMajorRecords().Any(x => x.FormKey.ModKey != mod.ModKey || x.FormKey.ID > 0xFFF || x.IsDeleted)
    || !check.ModHeader.MasterReferences.Select(m => m.Master.FileName.String).ToHashSet().SetEquals(["Skyrim.esm", "MilkModNEW.esp", "MMEAlert.esp"])
    || q.Aliases.Count != count + 1 || q.VirtualMachineAdapter!.Aliases.Count != count + 1
    || check.DialogTopics.Count != 2
    || check.DialogTopics.SelectMany(t => t.Responses).Count(r =>
        r.Conditions.Any(c => c.Data is GetPlayerTeammateConditionData) &&
        r.Conditions.Any(c => c.Data is GetSittingConditionData) &&
        r.Conditions.Any(c => c.Data is GetSleepingConditionData)) != 1
    || check.Packages.Count != count || check.Globals.Count != count + 2)
    throw new InvalidDataException("Invalid follower component");
for (int i = 1; i <= count; i++) {
    var slot = q.Aliases.Single(a => a.ID == i);
    var pack = check.Packages.Single(p => p.FormKey == slot.PackageData.Single().FormKey);
    var gate = (GetGlobalValueConditionData)pack.Conditions[1].Data;
    if (pack.EditorID != $"MMEExt_FollowPlayer{i:D2}" ||
        gate.Global.Link.FormKey != check.Globals.Single(g => g.EditorID == $"MMEExt_FollowAllowed{i:D2}").FormKey ||
        q.VirtualMachineAdapter.Aliases.Single(a => a.Property.Alias == i).Scripts.Single().Name != "MMEManagedActorAlias")
        throw new InvalidDataException($"Wrong slot binding {i}");
}
uint questId = ((uint)check.ModHeader.MasterReferences.Count << 24) | q.FormKey.ID;
File.WriteAllBytes(Path.Combine(output,"SEQ",Path.ChangeExtension(file,"seq")), BitConverter.GetBytes(questId));
Console.WriteLine($"PASS {count} follower slots, package gates, dialogue, ESL and clean records. Quest {questId:X8}");
