Scriptname MMESprayWardrobe Hidden
{Only the garment covering the chest can stop Milk Spray.}

Int Function Mode(Actor who) Global
    Int choice = StorageUtil.GetIntValue(who,"MMESpray.Strip",-1)
    If choice < 0 || choice > 2
        Return MMESpraySettings.ArmorMode()
    EndIf
    Return choice
EndFunction

Function SetMode(Actor who, Int choice) Global
    If !who || choice < -1 || choice > 2
        Return
    EndIf
    If choice == -1
        StorageUtil.UnsetIntValue(who,"MMESpray.Strip")
    Else
        StorageUtil.SetIntValue(who,"MMESpray.Strip",choice)
    EndIf
    UpdateCaster(who)
EndFunction

Function UpdateCaster(Actor who) Global
    If who && who.Is3DLoaded() && !who.IsDead()
        MMESprayControl stream = MMESprayRoster.Control(who)
        If stream
            stream.SyncWardrobe()
        EndIf
    EndIf
EndFunction

; The master switch also affects casters with personal armor settings.
Function Refresh(Bool allCasters = false) Global
    Actor playerRef = Game.GetPlayer()
    UpdateCaster(playerRef)
    Int i = StorageUtil.FormListCount(None,"MMESpray.Taught")
    While i > 0
        i -= 1
        Actor who = StorageUtil.FormListGet(None,"MMESpray.Taught",i) as Actor
        If who && who != playerRef
            Int choice = StorageUtil.GetIntValue(who,"MMESpray.Strip",-1)
            If allCasters || choice < 0 || choice > 2
                UpdateCaster(who)
            EndIf
        EndIf
    EndWhile
EndFunction

Bool Function Eligible(Actor who) Global
    Return MMEAlertsController.IsExtensionsEnabled() && MMESprayRoster.Eligible(who) && MMEExtensionsAPI.IsMilkMaid(who)
EndFunction

Bool Function Locked(Actor who, Armor body) Global
    Return MMETimedArmorLock.IsLocked(who) && MMETimedArmorLock.GetLockedArmor(who) == body
EndFunction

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
    ElseIf fitting == 2
        Return 2
    ElseIf kind == 2 || kind == 3
        Return kind
    EndIf
    Return 0
EndFunction

; Negative means compatible gear. Only -1 earns the milking discount.
; Zero means ordinary clothing and a positive code blocks the cast.
Int Function Policy(Int kind, Int fitting, Bool locked, Bool protectedItem) Global
    Int blockCode = Reason(kind,fitting,locked,protectedItem)
    If blockCode
        Return blockCode
    EndIf
    If kind == 1 || fitting == 1
        Return -1
    ElseIf kind == 4 || fitting == 4
        Return -2
    EndIf
    Return 0
EndFunction

; The sliders store tenths of a unit. Keep the full fraction down to the
; final debit, even for a 0.1 cost with a 95% discount.
Float Function MilkPrice(Int tenths, Int policy, Int efficiency) Global
    If policy == -1 && efficiency > 0
        Return tenths * (100 - efficiency) / 1000.0
    EndIf
    Return tenths / 10.0
EndFunction

Int Function Check(Actor who, Armor body) Global
    Int result = Inspect(who,body)
    If result < 0
        Return 0
    EndIf
    Return result
EndFunction

Int Function Inspect(Actor who, Armor body) Global
    If !body
        Return 0
    EndIf
    ; A stale attachment view must not allow a parasite to be stripped.
    If MMEItemAttachments.Identity(who, body) == ""
        Return 7
    EndIf
    Int fitting = MMEExtensionsNative.GetWornItemAttachmentClass(who, body)
    Bool isLocked = Locked(who,body)
    MilkQUEST milk = MMEState.Milk()
    Int kind = MMEArmorScript.ClassifyOriginalArmorInternal(milk, body, "Milk Spray", who, true)
    If !kind
        kind = MMECustomArmorRegistry.ClassifyCustomArmor(body)
    EndIf
    Int reasonCode = Policy(kind, fitting, isLocked, false)
    If reasonCode > 0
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
            ElseIf !reasonCode && (label == "SexLabNoStrip" || label == "NoStrip" || label == "OStimNoStrip")
                Return 7
            EndIf
        EndIf
    EndWhile
    ; A no-strip tag on a compatible cuirass is honored by leaving it on.
    If !reasonCode && !MMEArmorScript.IsStripSafeByFramework(milk, body)
        Return 7
    EndIf
    Return reasonCode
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
