using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;

static class PatronLines
{
    public static readonly string[] ManualLead = [
        "Well, now that you mention it...",
        "Let me have a good look at the menu...",
        "I was just admiring the selection!",
        "Funny you should ask. I was thinking...",
        "Oh, I've got quite an appetite!",
    ];

    public static readonly string[] FeedAsk = [
        "Could I have a drink straight from the tap? Either one will do!",
        "I'm terribly thirsty. May I put my lips to one of those lovely jugs?",
        "Would you mind nursing a weary traveler? I've got a very thirsty mouth!",
        "Any chance of a little milk? I like to get my nose right into the dairy!",
        "Could I drink from those magnificent melons? I'll leave the rind!",
    ];

    public static readonly string[] FeedConfirm = [
        "Splendid! I've been looking forward to drinking straight from the source!",
        "Lovely! Two jugs of fresh milk and nowhere else I'd rather be!",
        "By the Nine! I've never been so happy to be thirsty!",
        "Excellent! If I start drowning in milk, give me another minute!",
        "What a relief! I've been eyeing those milk jugs since you walked in!",
    ];

    public static readonly string[] ShowAsk = [
        "Could I watch you milk those magnificent jugs? I'll pay for a front-row seat!",
        "Do those two put on a milking show? Or must I buy separate tickets?",
        "Could you milk yourself for me? I've always wanted to see those two working girls in action!",
        "How about a private milking performance? I promise to applaud both ladies equally!",
        "Could I watch you milk those beauties? I've brought enough coin for an encore!",
    ];

    public static readonly string[] ShowConfirm = [
        "Splendid! I'll try to hold my applause until both girls have finished!",
        "Wonderful! Milk those beauties for me, darling. I'll try to remember to blink!",
        "A private milking show! Suddenly, every septim I've earned feels worthwhile!",
        "Lovely! You handle the milking, and I'll handle the applause!",
        "Wonderful! I'll take the closest seat in the splash zone!",
    ];

    public static readonly string[] SexAsk = [
        "I hear you offer milk. Any chance of a roll in the hay with the milkmaid?",
        "How much for a little private company? Preferably with considerably less clothing!",
        "Could I purchase a little quality time with the milkmaid herself? Dibella would approve!",
        "Could we skip the milk and get straight to the part where we both get undressed?",
        "Fancy a paid tumble together? My purse is considerably fuller than my social calendar!",
    ];

    public static readonly string[] SexConfirm = [
        "Deal! I've been saving my stamina for a tumble like this!",
        "Wonderful! If anyone asks, we're celebrating Dibella's teachings!",
        "Excellent! I knew those stamina potions would come in handy!",
        "You've got yourself a deal! I'll apologize to my knees later!",
        "Gladly! I haven't been this eager to get out of my trousers in years!",
    ];

    public static readonly string[] Decline = [
        "Sorry, darling. These girls are on their break!",
        "Tempting, love, but I'm keeping my assets to myself today.",
        "Sorry, darling. The dairy's closed for maintenance!",
        "Not today, love. Even Dibella takes a day off!",
        "No, love. These two have plans, and I'm rather attached to them!",
    ];

    public static readonly string[] DeclineReply = [
        "A shame. I was looking forward to meeting all three of you!",
        "Fair enough. I'll take my disappointment out for a drink.",
        "Well, there goes the highlight of my afternoon!",
        "Another time, then. I'll try to contain my enthusiasm.",
        "Of course. Good things come to those who wait. Usually in pairs!",
    ];

    public static readonly string[] SplashAfter = [
        "Bravo! Do the girls take tips, or should I buy them a towel?",
        "That hit the spot! And the rest of me! Where do I leave a tip?",
        "I've paid more for worse showers! Where shall I put the extra coin?",
        "By Dibella! I'm drenched! Where shall I slip the gratuity?",
        "A standing ovation! As soon as I stop dripping. Where do I tip the fountains?",
    ];

    public static readonly string[] Opening = [
        "Are you thirsty? How about a sip from my juicy melons?",
        "Fancy a milkshake, darling? I ran all the way over here!",
        "My eyes are up here, darling. Fortunately, the refreshments are down there!",
        "You've been staring at the menu long enough, darling. Care to order?",
        "Thirsty, love? I've got two very good reasons to skip the tavern!",
    ];

    public static readonly string[] FeedRequest = [
        "I'm positively parched! I could drink every drop of your sweet nectar!",
        "Absolutely! I've always preferred my milk in its original packaging.",
        "By the Nine! I've been weaned for far too long!",
        "Gladly! I've been looking for a good pair of drinking companions!",
        "Aye! And here I thought the best pair of jugs in Skyrim belonged to the innkeeper!",
    ];

    public static readonly string[] FeedReply = [
        "Then drink deep, darling! These girls have plenty to share!",
        "Help yourself, darling. Just remember to come up for air!",
        "Mind the teeth, darling. These are returnable containers!",
        "Take your pick, love. Or try both! I've never been able to tell which one's sweeter.",
        "Come closer, darling. I haven't mastered delivery at a distance yet!",
    ];

    public static readonly string[] FeedAfter = [
        "Now that is what I call a refreshing milk break!",
        "I haven't been this happy with a mouthful since the Sweetroll Festival!",
        "By the Nine! I nearly drowned a very happy death!",
        "That's the closest I've ever come to joining the Greybeards. Look at this mustache!",
        "I believe I've just developed a drinking problem.",
    ];

    public static readonly string[] FeedClose = [
        "Another satisfied customer. Mind you leave some room for next time!",
        "Come back soon, darling. These girls refill themselves!",
        "A pleasure doing business with you. Both of us agree!",
        "Do tell your friends! Word of mouth is terribly important in my profession.",
        "Off you go, darling. And wipe your chin before someone gets jealous!",
    ];

    public static readonly string[] ShowRequest = [
        "Actually, could I watch you milk those beauties instead? I do love a good show!",
        "How about a milking show instead? I've already picked out my favorite pair of performers!",
        "I'd rather watch you milk yourself. I've always preferred live entertainment!",
        "How about a little milking performance? I hear those two are quite the double act!",
        "Could I watch you milk those magnificent melons instead? I'll supply the applause!",
    ];

    public static readonly string[] ShowReply = [
        "Keep your hands on your purse, darling. I'll handle the milking!",
        "Certainly! Although I must warn you, the front row gets wet!",
        "Watch closely, darling. Milking these beauties is all in the wrist!",
        "Of course! The girls have been rehearsing their milking routine all morning!",
        "Find yourself a good spot, darling. These two are about to earn their keep!",
    ];

    public static readonly string[] ShowAfter = [
        "Bravo! Do the girls take tips?",
        "Magnificent! Where do I leave a little something for the performers?",
        "That milking show deserves a standing ovation! And perhaps a little extra coin?",
        "Those two have certainly earned a bonus! Where shall I deposit it?",
        "Spectacular! Is there a collection box for these two talented ladies?",
    ];

    public static readonly string[] ShowClose = [
        "Slip it right between them, darling. A lady's got to keep her coin somewhere!",
        "Right down the middle, darling. The girls split everything equally!",
        "Between the girls, darling. That's my personal savings account!",
        "Just tuck it into the valley, love. Mind you don't go exploring!",
        "Right between them, darling. Safest vault in Skyrim, and considerably softer!",
    ];

    public static readonly string[] SexRequest = [
        "Tempting, but how about a full-course meal? You look absolutely delicious!",
        "Actually, I'd rather spend my septims on a little private time with the Milk Maid!",
        "Could I have a little something more intimate? Preferably with considerably less clothing!",
        "How much for a tumble with the Milk Maid herself? I've already had breakfast!",
        "How about a little roll in the hay instead? I'll happily pay for the privilege!",
    ];

    public static readonly string[] SexReply = [
        "For a few septims, my whole body's on the menu, darling! These girls are just the appetizers!",
        "Certainly, darling! It'll cost you a few septims and whatever remains of your stamina!",
        "For a few septims, I'm all yours! I hope you've been putting points into Stamina!",
        "A few septims and you've got yourself a deal! I'll even throw in the heavy breathing for free!",
        "For a few septims, gladly! Let's give Dibella something to smile about!",
    ];

    public static readonly string[] SexAfter = [
        "I've never been so full and still wanted seconds!",
        "By Dibella! I think I've just discovered an entirely new school of magic!",
        "I think I saw Sovngarde! Twice!",
        "I may never walk quite the same again. Worth every moment!",
        "Eight Divines! That was absolutely magnificent!",
    ];

    public static readonly string[] SexClose = [
        "Careful, darling! Seconds cost extra!",
        "Catch your breath, darling. I charge by the visit, not by the gasp!",
        "Take your time getting up, love. The floor and I have both seen worse!",
        "If you leave here limping, darling, blame an arrow to the knee!",
        "Do come again, darling. In every sense of the word!",
    ];

    public static readonly string[] PaidOpening = [
        "Are you thirsty? How about a sip from my juicy melons for a few septims?",
        "A milkshake for a few septims, darling? I ran all the way over here!",
        "My eyes are up here, darling. A few septims buys the refreshments down there!",
        "You've been staring at the menu long enough, darling. Got a few septims?",
        "A few septims for a drink, love? I've got two very good reasons to skip the tavern!",
    ];

    public static readonly string[] PaidFeedClose = [
        "Come back soon, darling! I'll be full again before your purse is!",
        "Come back soon, darling. These girls refill themselves!",
        "A pleasure doing business with you. Both of us agree!",
        "Do tell your friends! Word of mouth is terribly important in my profession.",
        "Off you go, darling. And wipe your chin before someone gets jealous!",
    ];

    public static readonly string[] FreeSexReply = [
        "My whole body's on the menu, darling! These girls are just the appetizers!",
        "Certainly, darling! It'll only cost you whatever remains of your stamina!",
        "I'm all yours! I hope you've been putting points into Stamina!",
        "You've got yourself a deal! I'll even throw in the heavy breathing!",
        "Gladly, darling! Let's give Dibella something to smile about!",
    ];

    public static readonly string[] FreeSexClose = [
        "Careful, darling! Save some room for dessert!",
        "Catch your breath, darling. I've got plenty of time for an encore!",
        "Take your time getting up, love. The floor and I have both seen worse!",
        "If you leave here limping, darling, blame an arrow to the knee!",
        "Do come again, darling. In every sense of the word!",
    ];

    public static readonly string[] FreeSexAsk = [
        "I hear you offer milk. Any chance of a roll in the hay with the milkmaid?",
        "Fancy a little exercise together? The sort we ought to take our clothes off for?",
        "How about a little more than milk? I'd like to get to know you in the Dibellan sense!",
        "Could we skip the milk and get straight to the part where we both get undressed?",
        "How about a little tumble together? I promise I won't just lie there admiring the view!",
    ];

    public static readonly string[] FreeSexRequest = [
        "Tempting, but how about a full-course meal? You look absolutely delicious!",
        "Actually, I'm rather more interested in the Milk Maid than the milk!",
        "Could I have a little something more intimate? Preferably with considerably less clothing!",
        "I'm afraid it's more than my thirst that needs satisfying!",
        "How about a little roll in the hay? I've been told I need more exercise!",
    ];

    public static readonly string[] FreeShowAsk = [
        "Could I watch you milk those magnificent jugs? I'd love a front-row seat!",
        "Do those two put on a milking show? I'd hate to miss the opening act!",
        "Could you milk yourself for me? I've always wanted to see those two working girls in action!",
        "How about a private milking performance? I promise to applaud both ladies equally!",
        "Could I watch you milk those beauties? I've saved my applause for the encore!",
    ];

    public static readonly string[] FreeShowReply = [
        "Hands in your lap, darling. I'll handle the milking!",
        "Certainly! Although I must warn you, the front row gets wet!",
        "Watch closely, darling. Milking these beauties is all in the wrist!",
        "Of course! The girls have been rehearsing their milking routine all morning!",
        "Find yourself a good spot, darling. I'll give you something to clap about!",
    ];

    public static readonly string[] FreeShowConfirm = [
        "Splendid! I'll try to hold my applause until both girls have finished!",
        "Wonderful! Milk those beauties for me, darling. I'll try to remember to blink!",
        "A private milking show! Suddenly, my day's looking up!",
        "Lovely! You handle the milking, and I'll handle the applause!",
        "Wonderful! I'll take the closest seat in the splash zone!",
    ];

    public static readonly string[] FreeShowAfter = [
        "Bravo! Both girls deserve a bow!",
        "I clapped so hard I nearly dropped my drink!",
        "Two leading ladies and not a single understudy!",
        "I came for the milk. I stayed for the view!",
        "Best double act in Skyrim!",
    ];

    public static readonly string[] FreeSplashAfter = [
        "Bravo! Any chance of a towel?",
        "That hit the spot! And the rest of me!",
        "I had a bath last night. I liked this one better!",
        "By Dibella! I'm drenched!",
        "I'd give you a standing ovation if the floor weren't so slippery!",
    ];

    public static readonly string[] FreeShowClose = [
        "Come back soon, darling. The girls love an audience!",
        "Thank you, darling! Both girls heard the applause!",
        "Our next performance starts as soon as the girls refill!",
        "I'll save you a spot in the front row, darling!",
        "Tell your friends, love. The girls are going on tour!",
    ];

    public static readonly string[][] Feed = [Opening, FeedRequest, FeedReply, FeedAfter, FeedClose];
    public static readonly string[][] Show = [Opening, ShowRequest, ShowReply, ShowAfter, ShowClose];
    public static readonly string[][] Sex = [Opening, SexRequest, SexReply, SexAfter, SexClose];
    public static readonly string[][] FreeSex = [Opening, FreeSexRequest, FreeSexReply, SexAfter, FreeSexClose];
    public static readonly string[][] Splash = [Opening, ShowRequest, ShowReply, SplashAfter, ShowClose];

    public static void Scene(SkyrimMod mod, DialogTopic topic, int slot, int turn)
    {
        var price = new FormKey(mod.ModKey, (uint)(0xF80 + slot));
        var service = new FormKey(mod.ModKey, (uint)(0xF90 + slot));
        // The original last INFO was an unconditional fallback. Random groups must be exclusive.
        // Reserve a separate block per slot and turn to keep added FormIDs stable.
        uint next = (uint)(0xA00 + slot * 0x100 + turn * 0x20);
        uint free = (uint)(0xAA0 + slot * 0x100 + turn * 10);
        foreach (var info in Drain(topic))
        {
            var conditions = info.Conditions.OfType<ConditionFloat>().ToArray();
            var kind = conditions.SingleOrDefault(c => c.Data is GetGlobalValueConditionData g && g.Global.Link.FormKey == service);
            var paid = conditions.Any(c => c.Data is GetGlobalValueConditionData g && g.Global.Link.FormKey == price);
            if (kind == null)
            {
                if (turn != 0) Require(info, service, 0);
                if (!paid && turn == 0) Require(info, price, 1, CompareOperator.NotEqualTo);
                if (!paid && turn == 4) Require(info, price, 0);
            }
            var pool = (int)(kind?.ComparisonValue ?? 0) switch {
                1 => Show[turn], 2 => Sex[turn], 3 => FreeSex[turn], 4 => Splash[turn],
                0 => paid ? (turn == 0 ? PaidOpening : PaidFeedClose) : Feed[turn],
                _ => throw new InvalidDataException("Unknown patron service")
            };
            // Add the free group in its own ID block to preserve the old paid lines.
            string[]? freePool = pool == ShowReply ? FreeShowReply : pool == ShowAfter ? FreeShowAfter :
                pool == SplashAfter ? FreeSplashAfter : pool == ShowClose ? FreeShowClose : null;
            if (freePool != null)
            {
                var alternate = info.Duplicate(new FormKey(mod.ModKey, free++));
                Require(alternate, price, 0);
                Expand(mod, topic, alternate, freePool, ref free, true);
                Require(info, price, 1, CompareOperator.GreaterThanOrEqualTo);
            }
            Expand(mod, topic, info, pool, ref next, true);
        }
    }

    public static void Require(DialogResponses info, FormKey key, int value, CompareOperator op = CompareOperator.EqualTo)
    {
        var condition = new GetGlobalValueConditionData();
        condition.Global.Link.SetTo(key);
        info.Conditions.Add(new ConditionFloat { Data=condition, ComparisonValue=value, CompareOperator=op });
    }

    const uint FirstManual = 0xB32;
    public static void RemoveAlternatives(DialogTopic topic)
    {
        foreach (var info in topic.Responses.Where(i => i.FormKey.ID >= FirstManual && i.FormKey.ID < FirstManual + 8).ToArray())
            topic.Responses.Remove(info);
    }

    public static void Manual(SkyrimMod mod, DialogTopic topic)
    {
        uint next = FirstManual;
        foreach (var info in Drain(topic))
            Expand(mod, topic, info, ManualLead, ref next, false);
    }

    static DialogResponses[] Drain(DialogTopic topic)
    {
        var original = topic.Responses.ToArray();
        topic.Responses.Clear();
        return original;
    }

    public static void Expand(SkyrimMod mod, DialogTopic topic, DialogResponses original, string[] pool, ref uint next, bool scene)
    {
        for (int i=0; i<pool.Length; i++)
        {
            var info = original;
            if (i != 0)
            {
                var key = new FormKey(mod.ModKey, next++);
                if (mod.EnumerateMajorRecords().Any(record => record.FormKey == key))
                    throw new InvalidDataException("Patron line ID occupied: " + key);
                info = new DialogResponses(key, SkyrimRelease.SkyrimSE) {
                    Flags = original.Flags!.DeepCopy(), VirtualMachineAdapter = original.VirtualMachineAdapter!.DeepCopy(),
                    Prompt = original.Prompt, FavorLevel = original.FavorLevel, FormVersion = original.FormVersion
                };
                foreach (var rule in original.Conditions) info.Conditions.Add(rule.DeepCopy());
                info.LinkTo.AddRange(original.LinkTo);
                if (!original.WalkAwayTopic.IsNull) info.WalkAwayTopic.SetTo(original.WalkAwayTopic.FormKey);
                info.Responses.Add(original.Responses.Single().DeepCopy());
            }
            info.Topic.SetTo(topic.FormKey);
            info.PreviousDialog = new FormLinkNullable<IDialogResponsesGetter>();
            if (topic.Responses.Count > 0) info.PreviousDialog.SetTo(topic.Responses.Last().FormKey);
            info.Flags!.Flags |= DialogResponses.Flag.Random;
            if (i == pool.Length-1) info.Flags.Flags |= DialogResponses.Flag.RandomEnd;
            info.Responses.Single().Text = pool[i];
            if (scene)
            {
                var script = info.VirtualMachineAdapter!.Scripts.Single(s => s.Name == "MMEPatronEncounterLine");
                if (i == 0) script.Properties.Add(new ScriptStringProperty { Name="SpokenLine", Flags=ScriptProperty.Flag.Edited });
                script.Properties.OfType<ScriptStringProperty>().Single(p => p.Name=="SpokenLine").Data = pool[i];
            }
            topic.Responses.Add(info);
        }
    }
}
