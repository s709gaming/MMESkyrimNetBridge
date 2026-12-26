using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;
using static PatronLines;

static class PatronApproaches
{
    const SkyrimRelease Release = SkyrimRelease.SkyrimSE;
    const string Script = "MMEPatronChoiceLine";
    static readonly string[][][] Requests = [
        [FeedAsk, FeedReply, FeedConfirm],
        [ShowAsk, ShowReply, ShowConfirm],
        [SexAsk, SexReply, SexConfirm],
        [FreeSexAsk, FreeSexReply, SexConfirm],
    ];

    static readonly string[][] FreeShow = [FreeShowAsk, FreeShowReply, FreeShowConfirm];

    public static void AddPair(SkyrimMod mod, int slot, string suffix)
    {
        FormKey Key(int id) => new(mod.ModKey, (uint)(id + slot));
        var approach = mod.Scenes.Single(s => s.EditorID == "MMEExt_PatronApproachScene" + suffix).Duplicate(Key(0xE20));
        var travel = mod.Packages.Single(p => p.EditorID == "MMEExt_PatronApproach" + suffix).Duplicate(Key(0xE24));
        travel.EditorID = "MMEExt_PatronWalkToMaid" + suffix;
        var destination = (PackageDataLocation)travel.Data[0];
        destination.Name = "Maid";
        ((LocationFallback)destination.Location.Target).Data = 1;
        mod.Packages.Add(travel);
        approach.EditorID = "MMEExt_PatronApproachMaid" + suffix;
        approach.Phases.Single().Name = "Approach maid";
        var walk = approach.Actions.Single();
        walk.Name = "Walk to maid";
        walk.ActorID = 2;
        walk.Packages.Clear();
        walk.Packages.Add(new FormLink<IPackageGetter>(travel.FormKey));
        mod.Scenes.Add(approach);

        var offer = mod.Scenes.Single(s => s.EditorID == "MMEExt_PatronOffer" + suffix).Duplicate(Key(0xE10));
        offer.EditorID = "MMEExt_PatronRequest" + suffix;
        // Each pair gets a block of 3 topics plus 60 lines, independent of the original offer IDs.
        uint next = (uint)(0xE30 + slot * 0x40);
        for (int turn = 0; turn < 3; turn++)
        {
            var action = offer.Actions[turn];
            (action.ActorID, action.HeadtrackActorID) = (action.HeadtrackActorID, action.ActorID);
            var template = mod.DialogTopics.Single(t => t.FormKey == action.Topic.FormKey).Responses.Last();
            var topic = new DialogTopic(new FormKey(mod.ModKey, next++), Release) {
                EditorID = "MMEExt_PatronRequestLine" + turn + suffix, Priority = 50,
                Quest = new FormLinkNullable<IQuestGetter>(offer.Quest.FormKey),
                Category = DialogTopic.CategoryEnum.Scene, Subtype = DialogTopic.SubtypeEnum.Scene,
                SubtypeName = new RecordType("SCEN")
            };
            action.Topic.SetTo(topic.FormKey);
            mod.DialogTopics.Add(topic);
            for (int service = 0; service < Requests.Length; service++)
            {
                var info = template.Duplicate(new FormKey(mod.ModKey, next++));
                info.Conditions.Clear();
                info.Responses.Single().SpeakerIdleAnimation.Clear();
                info.Responses.Single().Flags |= DialogResponse.Flag.UseEmotionAnimation;
                Require(info, Key(0xF90), service);
                if (service == 1)
                {
                    uint free = (uint)(0xAE0 + slot * 0x100 + turn * 5);
                    var alternate = info.Duplicate(new FormKey(mod.ModKey, free++));
                    Require(alternate, Key(0xF80), 0);
                    Expand(mod, topic, alternate, FreeShow[turn], ref free, true);
                    Require(info, Key(0xF80), 1, CompareOperator.GreaterThanOrEqualTo);
                }
                Expand(mod, topic, info, Requests[service][turn], ref next, true);
            }
        }
        mod.Scenes.Add(offer);
    }

    static ConditionFloat Patron() => new() {
        Data = new GetIsAliasRefConditionData { ReferenceAliasIndex = 2 }, ComparisonValue = 1
    };

    static ConditionFloat Enabled(FormKey variant)
    {
        var global = new GetGlobalValueConditionData();
        global.Global.Link.SetTo(variant);
        return new ConditionFloat { Data = global, ComparisonValue = 1, CompareOperator = CompareOperator.GreaterThanOrEqualTo };
    }

    public static void AddPlayer(SkyrimMod mod)
    {
        FormKey Key(uint id) => new(mod.ModKey, id);
        var quest = Key(0x800);
        var yes = Key(0xE01);
        var no = Key(0xE02);
        mod.Globals.Add(new GlobalShort(yes, Release) { EditorID = "MMEExt_PatronAcceptVariant", Data = 0 });
        mod.Globals.Add(new GlobalShort(no, Release) { EditorID = "MMEExt_PatronDeclineVariant", Data = 0 });
        uint next = 0x900;
        var branch = new DialogBranch(Key(next++), Release) {
            EditorID = "MMEExt_PlayerPatronRequestBranch", Quest = new FormLink<IQuestGetter>(quest),
            Category = DialogBranch.CategoryType.Player, Flags = DialogBranch.Flag.Blocking
        };
        DialogTopic Topic(string id, float priority)
        {
            var topic = new DialogTopic(Key(next++), Release) {
                EditorID = "MMEExt_PlayerPatron" + id, Priority = priority,
                Category = DialogTopic.CategoryEnum.Topic, Subtype = DialogTopic.SubtypeEnum.Custom,
                SubtypeName = new RecordType("CUST"), Quest = new FormLinkNullable<IQuestGetter>(quest),
                Branch = new FormLinkNullable<IDialogBranchGetter>(branch.FormKey)
            };
            mod.DialogTopics.Add(topic);
            return topic;
        }
        DialogResponses Reply(int decision)
        {
            var info = new DialogResponses(Key(next++), Release) {
                Flags = new DialogResponseFlags { Flags = DialogResponses.Flag.ForceSubtitle |
                    (decision == 0 ? DialogResponses.Flag.WalkAway : DialogResponses.Flag.Goodbye) },
                VirtualMachineAdapter = new DialogResponsesAdapter {
                    Version = 5, ObjectFormat = 2,
                    ScriptFragments = new ScriptFragments {
                        FileName = Script, ExtraBindDataVersion = 2, OnBegin = new ScriptFragment {
                            ScriptName = Script, FragmentName = "Fragment_0", ExtraBindDataVersion = 1
                        }
                    }
                }
            };
            var script = new ScriptEntry { Name = Script };
            script.Properties.Add(new ScriptIntProperty { Name = "Decision", Data = decision, Flags = ScriptProperty.Flag.Edited });
            info.VirtualMachineAdapter.Scripts.Add(script);
            info.Responses.Add(new DialogResponse { ResponseNumber = 1, Emotion = Emotion.Happy, EmotionValue = 25 });
            info.Conditions.Add(Patron());
            return info;
        }
        // Keep both choices stable if the menu redraws. Only the NPC's reply is rolled by the engine.
        DialogTopic Choice(string name, bool accept, string[] prompts, string[] replies)
        {
            var topic = Topic(name, accept ? 55 : 45);
            topic.Name = prompts[0];
            for (int i = 0; i < prompts.Length; i++)
            {
                var info = Reply(accept ? 1 : 2);
                info.Prompt = prompts[i];
                Require(info, accept ? yes : no, i + 1);
                Expand(mod, topic, info, replies, ref next, false);
            }
            return topic;
        }

        var greeting = Topic("Request", 50);
        branch.StartingTopic.SetTo(greeting.FormKey);
        mod.DialogBranches.Add(branch);
        var decline = Choice("Decline", false, Decline, DeclineReply);
        void Offer(int service, string[][] lines)
        {
            bool free = lines == FreeShow;
            var accept = Choice(free ? "AcceptFreeShow" : "Accept" + service, true, lines[1], lines[2]);
            var info = Reply(0);
            info.Conditions.Add(Enabled(yes));
            info.Conditions.Add(Enabled(no));
            Require(info, Key(0xF90), service);
            if (service == 1)
                Require(info, Key(0xF80), free ? 0 : 1, free ? CompareOperator.EqualTo : CompareOperator.GreaterThanOrEqualTo);
            info.LinkTo.Add(accept.FormKey);
            info.LinkTo.Add(decline.FormKey);
            info.WalkAwayTopic.SetTo(decline.FormKey);
            Expand(mod, greeting, info, lines[0], ref next, false);
        }
        for (int service = 0; service < Requests.Length; service++)
            Offer(service, Requests[service]);
        Offer(1, FreeShow);
        AddForceGreet(mod, Key(0xE00), greeting, yes, no);
    }

    static void AddForceGreet(SkyrimMod mod, FormKey key, DialogTopic greeting, FormKey yes, FormKey no)
    {
        var player = FormKey.Factory("000014:Skyrim.esm");
        var package = new Package(key, Release) {
            EditorID = "MMEExt_PlayerPatronForceGreet", Type = Package.Types.Package,
            OwnerQuest = new FormLinkNullable<IQuestGetter>(greeting.Quest.FormKey),
            Flags = Package.Flag.PreferredSpeed, PreferredSpeed = Package.Speed.Run,
            InteruptFlags = Package.InterruptFlag.ObserveCombatBehavior | Package.InterruptFlag.FriendlyFireComments,
            ScheduleMonth = -1, ScheduleDayOfWeek = Package.DayOfWeek.Any, ScheduleHour = -1, ScheduleMinute = -1,
            DataInputVersion = 18, XnamMarker = new byte[] { 80 }
        };
        package.Conditions.Add(Patron());
        package.Conditions.Add(Enabled(yes));
        package.Conditions.Add(Enabled(no));
        // Skyrim.esm ForceGreet template inputs. 8 waits, 62 triggers, 75 controls speaking distance.
        package.PackageTemplate.SetTo(FormKey.Factory("03C1C4:Skyrim.esm"));
        var topic = new PackageDataTopic();
        var link = new TopicReference();
        link.Reference.SetTo(greeting.FormKey);
        topic.Topics.Add(link);
        package.Data[7] = topic;
        PackageDataLocation AtPlayer(uint radius)
        {
            var target = new LocationTarget();
            target.Link.SetTo(player);
            return new PackageDataLocation { Location = new LocationTargetRadius { Target = target, Radius = radius } };
        }
        package.Data[8] = AtPlayer(500);
        package.Data[62] = new PackageDataLocation { Location = new LocationTargetRadius {
            Target = new LocationFallback { Type = LocationTargetRadius.LocationType.NearSelf }, Radius = 5000
        } };
        package.Data[75] = AtPlayer(160);
        package.Data[79] = new PackageDataBool();
        package.Data[65] = new PackageDataBool { Data = true };
        var reference = new PackageTargetSpecificReference();
        reference.Reference.SetTo(player);
        package.Data[17] = new PackageDataTarget { Target = reference, Type = PackageDataTarget.Types.SingleRef };
        package.Data[22] = AtPlayer(5000);
        foreach (sbyte index in new sbyte[] { 26, 40, 29, 30, 31, 32, 33, 34, 36, 69, 81 })
            package.Data[index] = new PackageDataBool();
        package.Data[67] = new PackageDataFloat { Data = 50 };
        mod.Packages.Add(package);
    }
}
