using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;

const int count = 19;
// Saved games use aliases 1–10 for actors and 11–20 for their work locations.
// Append new pairs and keep the old record allocator on its original sequence.
static int ActorId(int slot) => slot <= 10 ? slot : 2 * slot - 1;
static int PointId(int slot) => slot <= 10 ? slot + 10 : 2 * slot;
uint extraReply = 0xB00;
const string file = "MME Extensions - Followers.esp";
var output = Path.GetFullPath(args.Single());
Directory.CreateDirectory(Path.Combine(output, "SEQ"));
var path = Path.Combine(output, file);
var mod = new SkyrimMod(ModKey.FromNameAndExtension(file), SkyrimRelease.SkyrimSE);
mod.ModHeader.Flags |= SkyrimModHeader.HeaderFlag.Small;
var player = FormKey.Factory("000014:Skyrim.esm");
var current = FormKey.Factory("05C84E:Skyrim.esm");
var maid = FormKey.Factory("04D53B:MilkModNEW.esp");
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

GlobalShort Gate(string name, int slot = 0) {
    var gate = new GlobalShort(slot <= 10 ? mod.GetNextFormKey() : new FormKey(mod.ModKey, (uint)(0xA00 + slot)), SkyrimRelease.SkyrimSE) { EditorID = name, Data = 0 };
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

var gates = new GlobalShort[count + 1];
for (int i = 1; i <= count; i++) {
    string suffix = i.ToString("D2");
    var gate = gates[i] = Gate("MMEExt_FollowAllowed" + suffix, i);
    var follow = MakePackage(i <= 10 ? mod.GetNextFormKey() : new FormKey(mod.ModKey, (uint)(0xA20 + i)), suffix, gate, 1, 180);
    mod.Packages.Add(follow);
    var slot = new QuestAlias {
        ID = (uint)ActorId(i), Name = "MMEExt_ManagedActor" + suffix, Type = QuestAlias.TypeEnum.Reference,
        Flags = QuestAlias.Flag.Optional | QuestAlias.Flag.AllowReserved
    };
    slot.PackageData.Add(new FormLink<IPackageGetter>(follow.FormKey));
    quest.Aliases.Add(slot);
    Bind(ActorId(i), "MMEManagedActorAlias");
}

Package MakePackage(FormKey key, string suffix, GlobalShort gate, int mode, float distance) {
    var follow = new Package(key, SkyrimRelease.SkyrimSE) {
        EditorID = "MMEExt_FollowPlayer" + suffix,
        PackageTemplate = new FormLink<IPackageGetter>(FormKey.Factory("019B2C:Skyrim.esm")),
        DataInputVersion = 4, Type = Package.Types.Package,
        ScheduleMonth = -1, ScheduleHour = -1, ScheduleMinute = -1, ScheduleDayOfWeek = Package.DayOfWeek.Any,
        Flags = Package.Flag.AllowSwimming | Package.Flag.IgnoreCombat, PreferredSpeed = Package.Speed.Run,
        InteruptFlags = Package.InterruptFlag.HellosToPlayer | Package.InterruptFlag.ReactionToPlayerActions
    };
    var target = new PackageTargetSpecificReference();
    target.Reference.SetTo(player);
    follow.Data.Add(0, new PackageDataTarget { Type = PackageDataTarget.Types.SingleRef, Target = target });
    follow.Data.Add(1, new PackageDataFloat { Data = distance });
    follow.Data.Add(2, new PackageDataFloat { Data = 400 });
    follow.Data.Add(4, new PackageDataBool { Data = true });
    follow.Data.Add(6, new PackageDataBool { Data = false });
    follow.Data.Add(8, new PackageDataBool { Data = false });
    var distanceMode = Enabled(movement);
    distanceMode.ComparisonValue = mode;
    follow.Conditions.Add(distanceMode);
    follow.Conditions.Add(Enabled(gate));
    follow.Conditions.Add(Member(current, 0));
    follow.Conditions.Add(new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = 0 });
    return follow;
}
// Keep the published form IDs. Only the greeting needs an override.
var core = SkyrimMod.CreateFromBinary(Path.Combine(output, "../../../MMEAlert.esp"), SkyrimRelease.SkyrimSE);
var original = core.DialogTopics.Single(t => t.FormKey == FormKey.Factory("06544A:MilkModNEW.esp"));
var greeting = original.DeepCopy();
var opening = greeting.Responses.Single(r => r.FormKey == FormKey.Factory("06544B:MilkModNEW.esp"));
greeting.Responses.Clear();
greeting.Responses.Add(opening);
var existing = opening.LinkTo.Select(x => x.FormKey).ToArray();
mod.DialogTopics.Add(greeting);
Dialogue("Invite", "Follow me on a milky adventure!", "Oh, absolutely! The girls are already bouncing with excitement!");
Dialogue("Dismiss", "Time to put the girls out to pasture. You're free to go!", "I'll miss you, but my cups could use a holiday!");

void RequireUnassignedMaid(DialogResponses reply) {
    reply.Conditions.Add(Member(maid, 1));
    reply.Conditions.Add(new ConditionFloat { Data = new GetSleepingConditionData(), ComparisonValue = 0 });
    for (int i = 1; i <= count; ++i)
        reply.Conditions.Add(new ConditionFloat {
            Data = new GetIsAliasRefConditionData { ReferenceAliasIndex = ActorId(i) }, ComparisonValue = 0
        });
}

// Gate 5 is a confirmed Work Here handoff. Wait, follow and combat keep their original guards.
ConditionFloat Borrowed(int i) {
    var gate = Enabled(gates[i]);
    gate.ComparisonValue = 5;
    return gate;
}

void Dialogue(string action, string prompt, string reply) {
    bool memberOnly = action is "Dismiss" or "Trade";
    string name = "MMEExt_Follower" + action;
    var branch = new DialogBranch(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
        EditorID = name + "Branch", Flags = 0, Quest = new FormLink<IQuestGetter>(quest.FormKey)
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
    if (action == "Trade") {
        var fragments = info.VirtualMachineAdapter.ScriptFragments!;
        fragments.OnEnd = fragments.OnBegin;
        fragments.OnBegin = null;
        info.Conditions.Add(Member(maid, 1));
    }
    info.Responses.Add(new DialogResponse { Text = reply, ResponseNumber = 1, Emotion = Emotion.Happy, EmotionValue = 30 });
    info.Conditions.Add(Enabled(controls));
    info.Conditions.Add(new ConditionFloat { Data = new IsChildConditionData(), ComparisonValue = 0 });
    if (action is "Wait" or "Resume" or "Work" or "Rest") {
        // One reply per slot pairs the speaker with her own movement gate.
        for (int i = 1; i <= count; ++i) {
            var response = i == 1 ? info.DeepCopy() : info.Duplicate(i <= 10 ? mod.GetNextFormKey() : new FormKey(mod.ModKey, extraReply++));
            response.EditorID += i.ToString("D2");
            response.Conditions.Add(new ConditionFloat {
                Data = new GetIsAliasRefConditionData { ReferenceAliasIndex = ActorId(i) }, ComparisonValue = 1
            });
            var state = Enabled(gates[i]);
            state.ComparisonValue = action switch { "Wait" => 1, "Resume" => 2, "Rest" => 3, _ => 0 };
            if (action == "Resume") state.CompareOperator = CompareOperator.GreaterThanOrEqualTo;
            if (action == "Work") {
                state.CompareOperator = CompareOperator.GreaterThan;
                var idle = Enabled(gates[i]);
                idle.CompareOperator = CompareOperator.LessThan;
                idle.ComparisonValue = 3;
                response.Conditions.Add(idle);
                state.Flags = Condition.Flag.OR;
            }
            response.Conditions.Add(state);
            var faction = Member(current, action == "Work" ? 1 : 0);
            var teammate = new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = action == "Work" ? 1 : 0 };
            if (action is "Work" or "Resume") faction.Flags = Condition.Flag.OR;
            response.Conditions.Add(faction);
            if (action == "Resume") {
                response.Conditions.Add(Borrowed(i));
                teammate.Flags = Condition.Flag.OR;
            }
            response.Conditions.Add(teammate);
            if (action == "Resume") response.Conditions.Add(Borrowed(i));
            topic.Responses.Add(response);
        }
        if (action is "Wait" or "Work") {
            // Keep every existing reply ID. A first duty uses the same line and script.
            var first = info.Duplicate(new FormKey(mod.ModKey, action == "Wait" ? 0x9DBu : 0x9DCu));
            first.EditorID += "First";
            RequireUnassignedMaid(first);
            if (action == "Wait") {
                first.Conditions.Add(Member(current, 0));
                first.Conditions.Add(new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = 0 });
            }
            topic.Responses.Add(first);
        }
    } else {
        if (memberOnly) {
            for (int i = 1; i <= count; i++) {
                info.Conditions.Add(new ConditionFloat {
                    Data = new GetIsAliasRefConditionData { ReferenceAliasIndex = ActorId(i) },
                    ComparisonValue = 1, Flags = i < count ? Condition.Flag.OR : 0
                });
            }
        } else {
            // Another mod can keep control when the player only asks her to follow.
            RequireUnassignedMaid(info);
        }
        topic.Responses.Add(info);
    }
    mod.DialogTopics.Add(topic);
}
// Clearing one of these aliases removes only our protection.
var protection = new Quest(mod.GetNextFormKey(), SkyrimRelease.SkyrimSE) {
    EditorID = "MMEExt_FollowerProtection", Flags = Quest.Flag.StartGameEnabled,
    Priority = 45, NextAliasID = count + 1, QuestFormVersion = 46
};
for (int i = 1; i <= count; i++) {
    protection.Aliases.Add(new QuestAlias {
        ID = (uint)i, Name = $"MMEExt_Essential{i:D2}", Type = QuestAlias.TypeEnum.Reference,
        Flags = QuestAlias.Flag.Optional | QuestAlias.Flag.AllowReserved | QuestAlias.Flag.Essential
    });
}
mod.Quests.Add(protection);
// Append variants so existing quests, slots and normal packages keep their IDs.
foreach (var (mode, label, distance) in new[] { (2, "Close", 120), (3, "Far", 300) }) {
    for (int i = 1; i <= count; i++) {
        var gate = gates[i];
        var pack = MakePackage(i <= 10 ? mod.GetNextFormKey() : new FormKey(mod.ModKey, (uint)(0xA20 + (mode - 1) * 32 + i)), $"{label}{i:D2}", gate, mode, distance);
        if (i <= 10 && pack.FormKey.ID != 0x81D + (mode - 2) * 10 + i)
            throw new InvalidDataException("Follow distance ID changed");
        mod.Packages.Add(pack);
        quest.Aliases.Single(a => a.ID == ActorId(i)).PackageData.Add(new FormLink<IPackageGetter>(pack.FormKey));
    }
}
// Append new forms so existing saves keep every published ID.
quest.NextAliasID = 2 * count + 1;
for (int i = 1; i <= count; ++i) {
    quest.Aliases.Add(new QuestAlias {
        ID = (uint)(PointId(i)), Name = $"MMEExt_WaitPoint{i:D2}",
        Type = QuestAlias.TypeEnum.Reference, Flags = QuestAlias.Flag.Optional
    });
    var sandbox = new Package(i <= 10 ? mod.GetNextFormKey() : new FormKey(mod.ModKey, (uint)(0xA80 + i)), SkyrimRelease.SkyrimSE) {
        EditorID = $"MMEExt_WaitHere{i:D2}", Type = Package.Types.Package,
        // Skyrim resolves the wait point against the package's owning quest.
        OwnerQuest = new FormLinkNullable<IQuestGetter>(quest.FormKey),
        PackageTemplate = new FormLink<IPackageGetter>(FormKey.Factory("01C254:Skyrim.esm")),
        DataInputVersion = 10, PreferredSpeed = Package.Speed.Walk,
        ScheduleMonth = -1, ScheduleHour = -1, ScheduleMinute = -1, ScheduleDayOfWeek = Package.DayOfWeek.Any,
        InteruptFlags = Package.InterruptFlag.HellosToPlayer | Package.InterruptFlag.ReactionToPlayerActions
    };
    sandbox.Data.Add(0, new PackageDataLocation { Location = new LocationTargetRadius {
        Target = new LocationFallback { Type = LocationTargetRadius.LocationType.AliasForReference, Data = PointId(i) },
        Radius = 512
    }});
    foreach (sbyte key in new sbyte[] {14, 1, 3, 4, 5, 6, 31, 7, 25, 27})
        sandbox.Data.Add(key, new PackageDataBool { Data = key is 1 or 4 or 5 or 6 or 31 });
    sandbox.Data.Add(29, new PackageDataFloat { Data = 50 });
    var active = Enabled(movement);
    active.CompareOperator = CompareOperator.GreaterThan;
    active.ComparisonValue = 0;
    sandbox.Conditions.Add(active);
    var wait = Enabled(gates[i]);
    wait.ComparisonValue = 2;
    wait.CompareOperator = CompareOperator.GreaterThanOrEqualTo;
    sandbox.Conditions.Add(wait);
    var offDuty = Enabled(gates[i]);
    offDuty.CompareOperator = CompareOperator.NotEqualTo;
    offDuty.ComparisonValue = 4;
    sandbox.Conditions.Add(offDuty);
    var solo = Member(current, 0);
    solo.Flags = Condition.Flag.OR;
    sandbox.Conditions.Add(solo);
    sandbox.Conditions.Add(Borrowed(i));
    sandbox.Conditions.Add(new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = 0, Flags = Condition.Flag.OR });
    sandbox.Conditions.Add(Borrowed(i));
    mod.Packages.Add(sandbox);
    quest.Aliases.Single(a => a.ID == ActorId(i)).PackageData.Add(new FormLink<IPackageGetter>(sandbox.FormKey));
}
Dialogue("Wait", "Stay here and give those melons a little rest.", "Finally! These girls have been bouncing halfway across Skyrim!");
Dialogue("Resume", "Come on, let's get those melons moving!", "Lead the way! I'll bring the refreshments!");
// Append new records to preserve form IDs, then arrange the visible commands.
Dialogue("Trade", "Let's see what you're carrying besides those two heavy burdens.", "Have a look! Just don't squeeze the merchandise!");
Dialogue("Work", "Work here. Let's put those girls on the payroll!", "I'll stay here and keep the customers thirsty!");
Dialogue("Rest", "Clock out and rest those girls here.", "Finally! Even a dairy gets a day off.");
var commands = new[] { "Invite", "Wait", "Resume", "Work", "Rest", "Trade", "Dismiss" }
    .Select(action => mod.DialogTopics.Single(t => t.EditorID == "MMEExt_Follower" + action).FormKey).ToArray();
for (int i = 0; i < commands.Length; ++i)
    opening.LinkTo.Insert(i, new FormLink<IDialogTopicGetter>(commands[i]));
// Own the calm effect so dismissal never removes another mod's spell or changes base AI.
var calm = new MagicEffect(new FormKey(mod.ModKey, 0x9CF), SkyrimRelease.SkyrimSE) {
    EditorID = "MMEExt_NoncombatantEffect", Name = "Milk Maid Noncombatant",
    CastType = CastType.ConstantEffect, TargetType = TargetType.Self,
    Archetype = new MagicEffectArchetype { Type = MagicEffectArchetype.TypeEnum.Calm, ActorValue = ActorValue.Aggression },
    MagicSkill = ActorValue.None, ResistValue = ActorValue.None,
    Flags = MagicEffect.Flag.NoHitEvent | MagicEffect.Flag.NoArea | MagicEffect.Flag.HideInUI
};
mod.MagicEffects.Add(calm);
var safety = new Spell(new FormKey(mod.ModKey, 0x9D0), SkyrimRelease.SkyrimSE) {
    EditorID = "MMEExt_Noncombatant", Name = "Milk Maid Noncombatant",
    Type = SpellType.Ability, CastType = CastType.ConstantEffect, TargetType = TargetType.Self
};
safety.Effects.Add(new Effect { BaseEffect = new FormLinkNullable<IMagicEffectGetter>(calm.FormKey),
    Data = new EffectData { Magnitude = 65535 } });
mod.Spells.Add(safety);
for (int i = 1; i <= count; i++) {
    var hold = new Package(new FormKey(mod.ModKey, (uint)((i <= 10 ? 0x9D0 : 0xAA0) + i)), SkyrimRelease.SkyrimSE) {
        EditorID = $"MMEExt_TakeCover{i:D2}", Type = Package.Types.Package,
        PackageTemplate = new FormLink<IPackageGetter>(FormKey.Factory("0503D0:Skyrim.esm")),
        Flags = Package.Flag.IgnoreCombat | Package.Flag.WeaponsUnequipped,
        DataInputVersion = 5, ScheduleMonth = -1, ScheduleHour = -1, ScheduleMinute = -1,
        ScheduleDayOfWeek = Package.DayOfWeek.Any,
        OwnerQuest = new FormLinkNullable<IQuestGetter>(quest.FormKey)
    };
    hold.Data.Add(0, new PackageDataLocation { Location = new LocationTargetRadius {
        Target = new LocationFallback { Type = LocationTargetRadius.LocationType.AliasForReference, Data = i },
        Radius = 32
    }});
    var gate = Enabled(gates[i]);
    gate.ComparisonValue = 4;
    hold.Conditions.Add(gate);
    hold.Conditions.Add(Member(current, 0));
    hold.Conditions.Add(new ConditionFloat { Data = new GetPlayerTeammateConditionData(), ComparisonValue = 0 });
    mod.Packages.Add(hold);
    quest.Aliases.Single(a => a.ID == ActorId(i)).PackageData.Add(new FormLink<IPackageGetter>(hold.FormKey));
}
mod.ModHeader.Stats.NextFormID = Math.Max(mod.ModHeader.Stats.NextFormID, extraReply);
// Keep the alias table ordered for both indexed and ID-based lookups.
var ordered = quest.Aliases.OrderBy(a => a.ID).ToList();
quest.Aliases.Clear();
quest.Aliases.AddRange(ordered);
mod.WriteToBinary(path);
var check = SkyrimMod.CreateFromBinary(path, SkyrimRelease.SkyrimSE);
var q = check.Quests.Single(x => x.FormKey == quest.FormKey);
var shields = check.Quests.Single(x => x.FormKey == protection.FormKey);
var nested = check.DialogTopics.Single(t => t.FormKey == original.FormKey);
var links = nested.Responses.Single().LinkTo.Select(x => x.FormKey).ToArray();
var added = check.DialogTopics.Where(t => t.FormKey.ModKey == mod.ModKey).Select(t => t.FormKey).ToHashSet();
var overrides = new HashSet<FormKey> { original.FormKey, opening.FormKey };
var trade = check.DialogTopics.Single(t => t.EditorID == "MMEExt_FollowerTrade").Responses.Single();
if (trade.VirtualMachineAdapter?.ScriptFragments?.OnEnd?.FragmentName != "Fragment_Trade" ||
    trade.VirtualMachineAdapter.ScriptFragments.OnBegin != null ||
    trade.Conditions.Count(c => c.Data is GetIsAliasRefConditionData) != count)
    throw new InvalidDataException("Trade requires a follower and must run after the reply");
if (nested.Responses.Single().FormKey != opening.FormKey || !links.SequenceEqual(commands.Concat(existing)) ||
    !added.SetEquals(commands) ||
    check.DialogBranches.Any(b => b.Flags.GetValueOrDefault().HasFlag(DialogBranch.Flag.TopLevel)) ||
    check.Quests.Count != 2 || shields.Aliases.Count != count)
    throw new InvalidDataException("Unexpected follower dialogue or protection change");
if (!check.ModHeader.Flags.HasFlag(SkyrimModHeader.HeaderFlag.Small)
    || check.EnumerateMajorRecords().Any(x => x.IsDeleted || (x.FormKey.ModKey == mod.ModKey ? x.FormKey.ID > 0xFFF : !overrides.Contains(x.FormKey)))
    || !check.ModHeader.MasterReferences.Select(m => m.Master.FileName.String).ToHashSet().SetEquals(["Skyrim.esm", "MilkModNEW.esp", "MMEAlert.esp"])
    || q.Aliases.Count != 2 * count + 1 || q.VirtualMachineAdapter!.Aliases.Count != count + 1
    || check.DialogTopics.Count != commands.Length + 1
    || check.DialogTopics.Where(t => added.Contains(t.FormKey)).SelectMany(t => t.Responses).Count(r =>
        !r.Conditions.Any(c => c.Data is GetPlayerTeammateConditionData or GetSittingConditionData) &&
        r.Conditions.Any(c => c.Data is GetSleepingConditionData)) != 2
    || check.Packages.Count != count * 5 || check.Globals.Count != count + 2)
    throw new InvalidDataException("Invalid follower component");
foreach (var action in new[] { "Wait", "Work" }) {
    var replies = check.DialogTopics.Single(t => t.EditorID == "MMEExt_Follower" + action).Responses;
    var first = replies.Single(r => r.EditorID == "MMEExt_Follower" + action + "ReplyFirst");
    var rules = first.Conditions.Cast<ConditionFloat>().ToArray();
    if (first.VirtualMachineAdapter?.ScriptFragments?.OnBegin?.FragmentName != "Fragment_" + action ||
        rules.Any(c => c.Flags.HasFlag(Condition.Flag.OR) || c.CompareOperator != CompareOperator.EqualTo) ||
        !rules.Any(c => c.Data is GetGlobalValueConditionData g && g.Global.Link.FormKey == controls.FormKey && c.ComparisonValue == 1) ||
        !rules.Any(c => c.Data is GetInFactionConditionData f && f.Faction.Link.FormKey == maid && c.ComparisonValue == 1) ||
        rules.Any(c => c.Data is GetInFactionConditionData f && f.Faction.Link.FormKey == current && c.ComparisonValue == 0) != (action == "Wait") ||
        rules.Any(c => c.Data is GetPlayerTeammateConditionData && c.ComparisonValue == 0) != (action == "Wait") ||
        !rules.Any(c => c.Data is GetSleepingConditionData && c.ComparisonValue == 0) ||
        !rules.Any(c => c.Data is IsChildConditionData && c.ComparisonValue == 0) ||
        !Enumerable.Range(1, count).All(i => rules.Any(c => c.Data is GetIsAliasRefConditionData a && a.ReferenceAliasIndex == ActorId(i) && c.ComparisonValue == 0)))
        throw new InvalidDataException($"Invalid first {action} order");
}
for (int i = 1; i <= count; i++) {
    var slot = q.Aliases.Single(a => a.ID == ActorId(i));
    if (slot.PackageData.Count != 5 || slot.PackageData[4].FormKey.ID != (i <= 10 ? 0x9D0 : 0xAA0) + i) throw new InvalidDataException("Missing distance");
    var waitPack = check.Packages.Single(p => p.FormKey == slot.PackageData[3].FormKey);
    var point = ((PackageDataLocation)waitPack.Data[0]).Location!;
    if (waitPack.FormKey.ID != (i <= 10 ? 0x831 : 0xA80) + i || waitPack.OwnerQuest.FormKey != q.FormKey || point.Radius != 512 ||
        point.Target is not LocationFallback { Type: LocationTargetRadius.LocationType.AliasForReference } alias ||
        alias.Data != PointId(i) || ((ConditionFloat)waitPack.Conditions[1]).ComparisonValue != 2 ||
        waitPack.Conditions[2].CompareOperator != CompareOperator.NotEqualTo ||
        waitPack.Conditions.Count(c => c is ConditionFloat { ComparisonValue: 5 } && c.Data is GetGlobalValueConditionData g && g.Global.Link.FormKey == gates[i].FormKey) != 2)
        throw new InvalidDataException($"Invalid wait point for slot {i}");
    foreach (var action in new[] {"Wait", "Resume", "Work", "Rest"}) {
        var replies = check.DialogTopics.Single(t => t.EditorID == "MMEExt_Follower" + action).Responses;
        var reply = replies.Single(r => r.Conditions.Any(c => c is ConditionFloat { ComparisonValue: 1 } &&
            c.Data is GetIsAliasRefConditionData a && a.ReferenceAliasIndex == ActorId(i)));
        var gateValue = action switch { "Wait" => 1, "Resume" => 2, _ => 3 };
        if (replies.Count != count + (action is "Wait" or "Work" ? 1 : 0) || ((ConditionFloat)reply.Conditions[3]).ComparisonValue != gateValue ||
            ((GetGlobalValueConditionData)reply.Conditions[3].Data).Global.Link.FormKey != gates[i].FormKey)
            throw new InvalidDataException($"Wrong {action} dialogue for slot {i}");
    }
    for (int m = 0; m < 3; ++m) {
        var variant = check.Packages.Single(p => p.FormKey == slot.PackageData[m].FormKey);
        if (((ConditionFloat)variant.Conditions[0]).ComparisonValue != m + 1 ||
            ((PackageDataFloat)variant.Data[1]).Data != new[] {180, 120, 300}[m] ||
            !variant.Conditions.Any(c => c.Data is GetPlayerTeammateConditionData))
            throw new InvalidDataException($"Invalid movement rules for slot {i}");
    }
    var pack = check.Packages.Single(p => p.FormKey == slot.PackageData[0].FormKey);
    var gate = (GetGlobalValueConditionData)pack.Conditions[1].Data;
    var shield = shields.Aliases.Single(a => a.ID == i);
    if (!shield.Flags.GetValueOrDefault().HasFlag(QuestAlias.Flag.Essential) || shield.PackageData.Count != 0 ||
        pack.EditorID != $"MMEExt_FollowPlayer{i:D2}" ||
        gate.Global.Link.FormKey != check.Globals.Single(g => g.EditorID == $"MMEExt_FollowAllowed{i:D2}").FormKey ||
        q.VirtualMachineAdapter.Aliases.Single(a => a.Property.Alias == ActorId(i)).Scripts.Single().Name != "MMEManagedActorAlias")
        throw new InvalidDataException($"Wrong slot binding {i}");
}
uint questId = ((uint)check.ModHeader.MasterReferences.Count << 24) | q.FormKey.ID;
File.WriteAllBytes(Path.Combine(output,"SEQ",Path.ChangeExtension(file,"seq")), BitConverter.GetBytes(questId)
    .Concat(BitConverter.GetBytes((questId & 0xFF000000) | protection.FormKey.ID)).ToArray());
Console.WriteLine($"PASS {count} follower slots, essential aliases, nested dialogue, ESL and only the greeting override. Quest {questId:X8}");
