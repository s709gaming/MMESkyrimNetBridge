Scriptname MMEVendorRecipients Hidden

Bool Function Trades(Actor vendor, Int kind) Global
    If !vendor || !MMEAlertsController.IsExtensionsEnabled() || !MMEVendorServices.InTrade(vendor, 0x051596)
        Return False
    EndIf
    If kind == 1
        Return MMEVendorServices.InTrade(vendor, 0x05091D)
    ElseIf kind == 2
        Return MMEVendorServices.InTrade(vendor, 0x05091C)
    EndIf
    Return kind == 3 && MMEVendorServices.InTrade(vendor, 0x05091E)
EndFunction

; A Maid can ask for a fitting even if she has only just met the player.
String Function WearerBlock(Actor who, Actor vendor, MilkQUEST milk) Global
    If !who || !vendor || !milk
        Return "Missing wearer, vendor or MME"
    EndIf
    If !MMEVendorServices.CanUseFittings(who, milk)
        Return "MME restricts fittings for this wearer"
    EndIf
    If who == Game.GetPlayer()
        Return ""
    EndIf
    If !who.Is3DLoaded() || who.GetParentCell() != vendor.GetParentCell() || vendor.GetDistance(who) > 2000.0
        Return "Bring the wearer closer to the vendor"
    ElseIf !milk.MilkMaidFaction || !who.IsInFaction(milk.MilkMaidFaction)
        Return "Register the wearer as a Milk Maid"
    ElseIf !MMEVendorServices.Nearby(who)
        Return "Wearer must be nearby, awake, non-hostile and out of combat"
    EndIf
    Return ""
EndFunction

Bool Function Eligible(Actor who, Actor vendor, MilkQUEST milk) Global
    Return WearerBlock(who, vendor, milk) == ""
EndFunction

; Check the same choices as the dialogue without starting a service.
String Function Check(Actor who, Actor vendor) Global
    If !MMEAlertsController.IsExtensionsEnabled()
        Return "MME Extensions is off"
    ElseIf !vendor || !MMEVendorServices.Nearby(vendor)
        Return "Choose a nearby available vendor"
    EndIf
    Int kind = 1
    While kind <= 3 && !Trades(vendor, kind)
        kind += 1
    EndWhile
    If kind > 3
        Return "Choose a blacksmith, alchemist or court mage"
    EndIf
    MilkQUEST milk = MMEState.Milk()
    String reason = WearerBlock(who, vendor, milk)
    If reason != ""
        Return reason
    EndIf
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    If who != player && roster.Find(who) < 0
        Return "Wearer is missing from the Milk Maid roster"
    EndIf
    Armor item = who.GetWornForm(0x4) as Armor
    If !item
        Return "Equip chest armor first"
    ElseIf MMETimedArmorLock.IsLocked(who)
        Return "Unlock the armor first"
    EndIf
    Int wanted = MMEItemAttachments.ServicePreviewState(who, kind)
    If wanted == 3
        If MMEItemAttachments.GetClassFast(who, item) > 0
            Return "Another fitting is attached. Ask its original trade to remove it"
        EndIf
        Return "This armor is protected"
    ElseIf wanted != 1 && wanted != 2
        Return "Wearer is busy or unavailable"
    EndIf
    ; Equal distances follow roster order, just like the picker.
    If who != player
        Float distance = player.GetDistance(who)
        Int ahead = 0
        Int i = 0
        Int ownSlot = roster.Find(who)
        While i < roster.Length
            Actor other = roster[i]
            If other && other != player && other != who && other.Is3DLoaded() && roster.Find(other) == i
                Float away = player.GetDistance(other)
                If (away < distance || (away == distance && i < ownSlot)) && Eligible(other, vendor, milk) && MMEItemAttachments.ServicePreviewState(other, kind) == wanted
                    ahead += 1
                    If ahead >= 3
                        Return "Three eligible Maids are closer. Stand nearer to the wearer"
                    EndIf
                EndIf
            EndIf
            i += 1
        EndWhile
    EndIf
    String fitting = "milk"
    If kind == 2
        fitting = "living"
    ElseIf kind == 3
        fitting = "parasite"
    EndIf
    If wanted == 2
        Return "|vendorAction=remove|vendorFitting=" + fitting
    EndIf
    Return "|vendorAction=add|vendorFitting=" + fitting
EndFunction

String Function Report(Actor who, Actor vendor) Global
    String result = Check(who, vendor)
    MMELog.MasterDiagnostic("[MME Fittings] check vendor=" + vendor + " wearer=" + who + " result=" + result)
    If StringUtil.Find(result, "|") == 0
        Return "|vendorEligible=true" + result
    EndIf
    Return "|vendorEligible=false|vendorReason=" + result
EndFunction

; Keep the original player topics until at least one Maid can use this trade.
Int Function Merge(Int current, Int maidState) Global
    If maidState == 1
        If current == 2 || current == 6 || current == 7
            Return 7
        EndIf
        Return 5
    ElseIf maidState == 2
        If current == 1 || current == 5 || current == 7
            Return 7
        EndIf
        Return 6
    EndIf
    Return current
EndFunction

; Once a topic is open, only the opposite service can change the menu.
Bool Function CanChangeMenu(Actor who, Int kind, Int current) Global
    If current != 5 && current != 6
        Return True
    EndIf
    Armor item = who.GetWornForm(0x4) as Armor
    If !item
        Return False
    EndIf
    If MMEExtensionsNative.GetDwemerItemIdentity(who, item) == "?"
        Return True
    EndIf
    Int attached = MMEExtensionsNative.GetWornItemAttachmentClass(who, item)
    Return (current == 5 && attached == kind) || (current == 6 && attached == 0)
EndFunction

Int Function Preview(Actor vendor, Int kind, Int current) Global
    If !Trades(vendor, kind)
        Return current
    EndIf
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If !milk
        Return current
    EndIf
    Actor player = Game.GetPlayer()
    Actor[] roster = milk.MilkMaid
    Int i = roster.Length
    While i > 0 && current != 7
        i -= 1
        Actor who = roster[i]
        If who && who != player && who.Is3DLoaded() && CanChangeMenu(who, kind, current) && Eligible(who, vendor, milk)
            current = Merge(current, MMEItemAttachments.ServicePreviewState(who, kind))
        EndIf
    EndWhile
    MMELog.MasterDiagnostic("[MME Fittings] preview vendor=" + vendor + " kind=" + kind + " state=" + current)
    Return current
EndFunction

; Slot zero belongs to the player. A vendor competes for the same three places.
Int Function Rank(Float[] distances, Float distance) Global
    Int i = 1
    While i < 4 && distances[i] <= distance
        i += 1
    EndWhile
    Return i
EndFunction

Actor[] Function Candidates(Actor vendor, MilkQUEST milk, Int kind, Int wanted) Global
    Actor[] people = new Actor[4]
    Float[] distances = Utility.CreateFloatArray(4, 99999.0)
    Actor player = Game.GetPlayer()
    If Eligible(player, vendor, milk) && MMEItemAttachments.ServiceState(player, kind) == wanted
        people[0] = player
    EndIf
    Actor[] roster = milk.MilkMaid
    Int i = 0
    While i < roster.Length
        Actor who = roster[i]
        If who && who != player && people.Find(who) < 0 && Eligible(who, vendor, milk)
            Float distance = player.GetDistance(who)
            Int slot = Rank(distances, distance)
            If slot < 4 && MMEItemAttachments.ServiceState(who, kind) == wanted
                Int j = 3
                While j > slot
                    people[j] = people[j - 1]
                    distances[j] = distances[j - 1]
                    j -= 1
                EndWhile
                people[slot] = who
                distances[slot] = distance
            EndIf
        EndIf
        i += 1
    EndWhile
    Return people
EndFunction

Int Function Ask(String prompt, String[] labels) Global
    Int ticket = MMEExtensionsNative.ChooseWearer(prompt, labels)
    If ticket <= 0
        MMELog.MasterDiagnostic("[MME Fittings] picker unavailable | ticket=" + ticket)
        Return -1
    EndIf
    Int answer = 0
    Int retries = 50
    While answer == 0 && retries > 0
        Utility.WaitMenuMode(0.2)
        answer = MMEExtensionsNative.ArmorServiceAnswer(ticket, False)
        If answer == 0 && !UI.IsMenuOpen("MessageBoxMenu")
            retries -= 1
        EndIf
    EndWhile
    MMEExtensionsNative.ArmorServiceAnswer(ticket, True)
    Return answer - 10
EndFunction

Function Choose(Actor vendor, Int kind, Bool adding) Global
    MilkQUEST milk = Quest.GetQuest("MME_MilkQUEST") as MilkQUEST
    If !milk || !Trades(vendor, kind) || !MMEVendorServices.Nearby(vendor)
        Changed()
        Return
    EndIf
    Int wanted = 2
    If adding
        wanted = 1
    EndIf
    Int route = (kind - 1) * 2 + wanted
    Actor[] people = Candidates(vendor, milk, kind, wanted)
    Int first = 0
    If !people[0]
        first = 1
    EndIf
    Int endSlot = first
    While endSlot < 4 && people[endSlot]
        endSlot += 1
    EndWhile
    If endSlot == first
        Changed()
        Return
    EndIf
    String[] labels = Utility.CreateStringArray(endSlot - first + 1)
    labels[0] = MMELocalization.Text("Cancel")
    Armor[] items = new Armor[4]
    String[] identities = new String[4]
    String[] names = new String[4]
    Int i = first
    While i < endSlot
        Actor candidate = people[i]
        String label = candidate.GetDisplayName()
        If i == 0
            label = MMELocalization.Text("For me")
        EndIf
        names[i] = label
        labels[i - first + 1] = label
        items[i] = candidate.GetWornForm(0x4) as Armor
        identities[i] = MMEItemAttachments.Identity(candidate, items[i])
        MMELog.MasterDiagnostic("[MME Fittings] choice=" + label + " actor=" + candidate + " item=" + items[i])
        i += 1
    EndWhile
    ; A shared name still points to a specific person, even if they move.
    i = 1
    While i < endSlot
        Int j = 1
        While j < endSlot
            If i != j && items[i] && names[i] == names[j]
                labels[i - first + 1] = labels[i - first + 1] + " (" + items[i].GetName() + " #" + i + ")"
                j = endSlot
            EndIf
            j += 1
        EndWhile
        i += 1
    EndWhile
    Int button = Ask(Question(route), labels)
    MMELog.MasterDiagnostic("[MME Fittings] route=" + route + " button=" + button)
    If button == 0
        Return
    ElseIf button < 0 || button >= labels.Length
        Changed()
        Return
    EndIf
    i = first + button - 1
    Actor who = people[i]
    ; Only recheck the chosen slot. A new arrival must never inherit the order.
    If !Trades(vendor, kind) || !MMEVendorServices.Nearby(vendor) || !who || (i > 0 && milk.MilkMaid.Find(who) < 0) || !Eligible(who, vendor, milk)
        MMELog.MasterDiagnostic("[MME Fittings] participant unavailable | wearer=" + who)
        Changed()
        Return
    EndIf
    If !items[i] || who.GetWornForm(0x4) != items[i] || identities[i] == "" || MMEItemAttachments.Identity(who, items[i]) != identities[i]
        Changed()
        Return
    EndIf
    String line = vendor.GetDisplayName() + "\n\n" + Reply(route, who == Game.GetPlayer(), who == vendor)
    Bool success = MMEItemAttachments.FitWithReply(who, items[i], kind, adding, True, line)
    MMELog.MasterDiagnostic("[MME Fittings] vendor=" + vendor + " wearer=" + who + " route=" + route + " success=" + success)
    If !success
        Changed()
        Return
    EndIf
    String request = "add:"
    If !adding
        request = "remove:"
    EndIf
    String fitting = "milk"
    If kind == 2
        fitting = "living"
    ElseIf kind == 3
        fitting = "parasite"
    EndIf
    MMEArmorNotices.Done(vendor, who, request + fitting)
EndFunction

Function Changed() Global
    MMELog.MasterDiagnostic("[MME Fittings] no eligible selection or armor changed")
    Debug.Notification(MMELocalization.Text("Armor state changed; no changes made"))
EndFunction

String Function Question(Int route) Global
    If route == 1
        Return MMELocalization.Text("Who gets the fittings?")
    ElseIf route == 2
        Return MMELocalization.Text("Whose girls need a little breathing room?")
    ElseIf route == 3
        Return MMELocalization.Text("Who needs a little affection?")
    ElseIf route == 4
        Return MMELocalization.Text("Who's had enough affection?")
    ElseIf route == 5
        Return MMELocalization.Text("Who's feeling adventurous?")
    ElseIf route == 6
        Return MMELocalization.Text("Whose tentacles need a new home?")
    EndIf
    Return ""
EndFunction

String Function Reply(Int route, Bool player, Bool own) Global
    If route == 1
        If player
            Return MMELocalization.Text("You Milk Maids do plenty for folks around here. I'll fit the collection pieces. On the house.")
        ElseIf own
            Return MMELocalization.Text("Me? Well, maybe it's time I tested my own handiwork.")
        EndIf
        Return MMELocalization.Text("She does plenty for folks around here. I'll fit her collection pieces. On the house.")
    ElseIf route == 2
        If player
            Return MMELocalization.Text("I'll strip the fittings off and leave the armor as it was. No charge for a milk maid.")
        ElseIf own
            Return MMELocalization.Text("Oh, thank the Divines. I was about to hammer around the problem.")
        EndIf
        Return MMELocalization.Text("I'll strip her fittings off and leave the armor as it was. No charge for a Milk Maid.")
    ElseIf route == 3
        If player
            Return MMELocalization.Text("I know just the thing. A naughty little creature, very affectionate, and surprisingly good at helping a Milk Maid find relief.")
        ElseIf own
            Return MMELocalization.Text("For me? I suppose I ought to try my own remedies.")
        EndIf
        Return MMELocalization.Text("I know just the thing for her. A naughty little creature, very affectionate.")
    ElseIf route == 4
        If player
            Return MMELocalization.Text("Had enough of your little friend already? Shame. It seemed rather attached to you.")
        ElseIf own
            Return MMELocalization.Text("Mine? Good. It's getting jealous of my mortar and pestle.")
        EndIf
        Return MMELocalization.Text("Has she had enough of her little friend already? Shame. It seemed rather attached to her.")
    ElseIf route == 5
        If player
            Return MMELocalization.Text("My kind of woman! I know just the thing. It'll wrap around you very nicely.")
        ElseIf own
            Return MMELocalization.Text("Me? Purely for research, of course.")
        EndIf
        Return MMELocalization.Text("My kind of woman! I know just the thing. It'll wrap around her very nicely.")
    ElseIf route == 6
        If player
            Return MMELocalization.Text("Of course. I'll save them for the next gal who might appreciate them.")
        ElseIf own
            Return MMELocalization.Text("Mine? Yes, well. Research concluded.")
        EndIf
        Return MMELocalization.Text("Of course. I'll find her tentacles a more appreciative home.")
    EndIf
    Return ""
EndFunction
