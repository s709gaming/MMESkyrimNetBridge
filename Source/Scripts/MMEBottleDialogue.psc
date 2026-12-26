Scriptname MMEBottleDialogue Hidden

; The encounter builder also reads these ten sets to create the spoken prompts.
; Order per buyer type: greeting, accept, paid, decline, declined.
String Function Line(Int group, Int pick) Global
    Int lineID = group * 5 + pick
    If lineID == 1
        Return MMELocalization.Text("Excuse me! Might I purchase a bottle of {Milk} for {Gold} gold? You've made me terribly thirsty!")
    ElseIf lineID == 2
        Return MMELocalization.Text("I've been admiring your merchandise! Would {Gold} gold buy me a bottle of {Milk}?")
    ElseIf lineID == 3
        Return MMELocalization.Text("By the Nine, what a lovely pair of... Ah! Is that {Milk}? I'll give you {Gold} gold for a bottle!")
    ElseIf lineID == 4
        Return MMELocalization.Text("How about {Gold} gold for a bottle of {Milk}? I've heard wonderful things about the ladies responsible!")
    ElseIf lineID == 5
        Return MMELocalization.Text("I've got {Gold} gold and a mouth that's been watering since you walked in! How about a bottle of {Milk}?")
    ElseIf lineID == 6
        Return MMELocalization.Text("Sold! One bottle of milk, with compliments from the girls!")
    ElseIf lineID == 7
        Return MMELocalization.Text("Of course! A bottle of my finest milk for my newest admirer!")
    ElseIf lineID == 8
        Return MMELocalization.Text("Certainly! Do savor that bottle of milk. It took quite a bit of squeezing!")
    ElseIf lineID == 9
        Return MMELocalization.Text("Here you are, sweetheart. One bottle of milk and two very satisfied producers!")
    ElseIf lineID == 10
        Return MMELocalization.Text("The bottle of milk is yours! Thank you for supporting a couple of hardworking local ladies!")
    ElseIf lineID == 11
        Return MMELocalization.Text("Wonderful! A bottle of milk and a lovely memory to go with it!")
    ElseIf lineID == 12
        Return MMELocalization.Text("Thank you! I'll be thinking of you with every swallow!")
    ElseIf lineID == 13
        Return MMELocalization.Text("Splendid! If this milk tastes half as good as you look, I'll be back!")
    ElseIf lineID == 14
        Return MMELocalization.Text("Excellent! Now, does every bottle of milk come with such a delightful view?")
    ElseIf lineID == 15
        Return MMELocalization.Text("A fine bottle of milk indeed! My compliments to both ladies!")
    ElseIf lineID == 16
        Return MMELocalization.Text("Sorry, darling. My bottled milk is already spoken for!")
    ElseIf lineID == 17
        Return MMELocalization.Text("Afraid not. You'll have to admire the merchandise from afar!")
    ElseIf lineID == 18
        Return MMELocalization.Text("Not today, sweetheart. I'm keeping every last bottle!")
    ElseIf lineID == 19
        Return MMELocalization.Text("Tempting, but I'm rather attached to my bottled milk!")
    ElseIf lineID == 20
        Return MMELocalization.Text("Sorry! I'm saving these bottles for someone particularly thirsty!")
    ElseIf lineID == 21
        Return MMELocalization.Text("A pity! And here I was getting my lips ready!")
    ElseIf lineID == 22
        Return MMELocalization.Text("Fair enough. Back to drinking water like a common peasant!")
    ElseIf lineID == 23
        Return MMELocalization.Text("Understandable. Quality milk is hard to come by!")
    ElseIf lineID == 24
        Return MMELocalization.Text("Perhaps another time! My thirst certainly isn't going anywhere.")
    ElseIf lineID == 25
        Return MMELocalization.Text("By the Nine, even the thought of your milk has left me thirsty!")
    ElseIf lineID == 26
        Return MMELocalization.Text("My, what an impressive supply! I'll give you {Gold} gold for all {Count} bottles of milk!")
    ElseIf lineID == 27
        Return MMELocalization.Text("Business is booming, and so, apparently, are you! How about {Gold} gold for all {Count} bottles of milk?")
    ElseIf lineID == 28
        Return MMELocalization.Text("I've been looking for a supplier with your considerable assets! All {Count} bottles of milk for {Gold} gold?")
    ElseIf lineID == 29
        Return MMELocalization.Text("By the Nine! You could keep half of Skyrim satisfied! I'll take all {Count} bottles of milk for {Gold} gold!")
    ElseIf lineID == 30
        Return MMELocalization.Text("Let's talk business. You have the jugs, I have the coin. {Count} bottles of milk, {Gold} gold for the lot?")
    ElseIf lineID == 31
        Return MMELocalization.Text("Sold! Every last bottle of milk is yours, darling!")
    ElseIf lineID == 32
        Return MMELocalization.Text("Deal! I'd shake your hand, but mine are rather tired from filling all those bottles!")
    ElseIf lineID == 33
        Return MMELocalization.Text("Take the whole lot, darling! I'll get started on your next shipment!")
    ElseIf lineID == 34
        Return MMELocalization.Text("My entire stock of bottled milk is yours! The girls send their regards!")
    ElseIf lineID == 35
        Return MMELocalization.Text("All yours! Who knew a good squeeze could be so profitable?")
    ElseIf lineID == 36
        Return MMELocalization.Text("Excellent! I've never been so pleased to handle such a large shipment!")
    ElseIf lineID == 37
        Return MMELocalization.Text("Wonderful! Do give those two magnificent workers a well-earned rest!")
    ElseIf lineID == 38
        Return MMELocalization.Text("Splendid! I suspect your bottled milk will have customers coming in droves!")
    ElseIf lineID == 39
        Return MMELocalization.Text("A fine investment! I'll be keeping a very close eye on your future production!")
    ElseIf lineID == 40
        Return MMELocalization.Text("Pleasure doing business with you! All three of you, of course!")
    ElseIf lineID == 41
        Return MMELocalization.Text("Sorry, darling. I'm keeping my assets liquid for now!")
    ElseIf lineID == 42
        Return MMELocalization.Text("Not today! These bottles are destined for other eager mouths!")
    ElseIf lineID == 43
        Return MMELocalization.Text("Afraid not. The girls and I have other business arrangements!")
    ElseIf lineID == 44
        Return MMELocalization.Text("Tempting, but I'm holding out for a better offer on my bottled milk!")
    ElseIf lineID == 45
        Return MMELocalization.Text("Sorry! You can't have everything a girl has to offer!")
    ElseIf lineID == 46
        Return MMELocalization.Text("A shame! I'd already cleared quite a generous space for your goods!")
    ElseIf lineID == 47
        Return MMELocalization.Text("Very well. I'll keep my purse ready and my hopes high!")
    ElseIf lineID == 48
        Return MMELocalization.Text("Understandable. A woman of your considerable resources has options!")
    ElseIf lineID == 49
        Return MMELocalization.Text("Perhaps next time! Good suppliers are so difficult to get one's hands on!")
    ElseIf lineID == 50
        Return MMELocalization.Text("Alas! My customers will have to settle for mead!")
    EndIf
    Return ""
EndFunction

String Function Fill(String sentence, String milk, Int bottles, Int gold) Global
    Return MMENarrationText.Render(sentence, "Milk", milk, "Count", bottles as String, "Gold", gold as String)
EndFunction

String Function Greeting(Int pick, String milk, Int bottles, Int gold) Global
    If pick <= 5
        Return Fill(Line(0, pick), milk, bottles, gold)
    EndIf
    Return Fill(Line(5, pick - 5), milk, bottles, gold)
EndFunction

; If native subtitles are unavailable, display the exact quote in a single decision.
String Function Prompt(Actor buyer, String greeting, String milk, Int bottles, Int gold, Int group, Int yes, Int no) Global
    String question = MMELocalization.Text("Sell one bottle of {Milk} for {Gold} gold?")
    If group == 5
        question = MMELocalization.Text("Sell all {Count} bottles of milk for {Gold} gold?")
    EndIf
    Return MMEForcedMilkDrink.GetActorName(buyer) + "\n" + greeting + "\n\n" + Fill(question, milk, bottles, gold) + "\n" + MMELocalization.Text("Accept") + " - " + Line(group + 1, yes) + "\n" + MMELocalization.Text("Decline") + " - " + Line(group + 3, no)
EndFunction
