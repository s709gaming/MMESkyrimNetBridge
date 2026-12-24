Scriptname MMESprayWardrobe Hidden
{Only the garment covering the chest can stop Milk Spray.}

Int Function Reason(Int kind, Int fitting, Bool locked, Bool protectedItem) Global
    If fitting == 3
        Return 5
    ElseIf locked
        If fitting > 0
            kind = fitting
        EndIf
        If kind >= 1 && kind <= 4
            Return kind
        EndIf
        Return 7
    ElseIf protectedItem
        Return 6
    ElseIf kind == 2 || kind == 3
        Return kind
    EndIf
    Return 0
EndFunction

Int Function Check(Actor who, Armor body) Global
    If !body
        Return 0
    EndIf
    ; A stale attachment view must not allow a parasite to be stripped.
    If MMEItemAttachments.Identity(who, body) == ""
        Return 7
    EndIf
    Int fitting = MMEExtensionsNative.GetWornItemAttachmentClass(who, body)
    Bool locked = MMETimedArmorLock.IsLocked(who) && MMETimedArmorLock.GetLockedArmor(who) == body
    MilkQUEST milk = MMEState.Milk()
    Int kind = MMEArmorScript.ClassifyOriginalArmorInternal(milk, body, "Milk Spray", who, true)
    If !kind && !fitting
        kind = MMECustomArmorRegistry.ClassifyCustomArmor(body)
    EndIf
    Int reasonCode = Reason(kind, fitting, locked, false)
    If reasonCode
        Return reasonCode
    EndIf
    Keyword[] tags = body.GetKeywords()
    Int i = tags.Length
    While i > 0
        i -= 1
        If tags[i]
            String label = tags[i].GetString()
            If StringUtil.Find(label, "zad_") == 0
                Return 6
            ElseIf label == "SexLabNoStrip" || label == "NoStrip" || label == "OStimNoStrip"
                Return 7
            EndIf
        EndIf
    EndWhile
    If !MMEArmorScript.IsStripSafeByFramework(milk, body)
        Return 7
    EndIf
    Return 0
EndFunction

String Function Notice(Int reasonCode) Global
    If reasonCode == 6
        Return MMELocalization.Text("Your restraints have rather strict opinions about public refreshments!")
    ElseIf reasonCode == 4
        Return MMELocalization.Text("Your Dwemer machinery refuses to authorize an unscheduled milk discharge!")
    ElseIf reasonCode == 2
        Return MMELocalization.Text("Your living armor tightens possessively. Sharing was never part of the agreement!")
    ElseIf reasonCode == 3
        Return MMELocalization.Text("Your tentacles object! Apparently, every last drop has already been claimed.")
    ElseIf reasonCode == 5
        Return MMELocalization.Text("Your little passenger refuses to share its favorite beverage!")
    ElseIf reasonCode == 1
        Return MMELocalization.Text("Your milking equipment insists all refreshments go through proper channels!")
    EndIf
    Return MMELocalization.Text("Your armor has other plans for those precious reserves!")
EndFunction
