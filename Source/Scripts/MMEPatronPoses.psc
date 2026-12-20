Scriptname MMEPatronPoses Hidden

; Every offer opens facing the customer (1-5). Feeding and milk play use a different
; one of those five. Only a sex follow-up can use poses 6-14, including Spankme1.
Int Function Pick(Bool special, Int previous, Int roll) Global
    Int first = 1
    If special
        first = 6
    EndIf
    Int choice = first + roll
    If previous >= first && choice >= previous
        choice += 1
    EndIf
    Return choice
EndFunction

Int Function Draw(Bool special, Int previous) Global
    Int upper = 4
    If special
        upper = 8
    EndIf
    If previous > 0 && (!special || previous == 6)
        upper -= 1
    EndIf
    Return Pick(special, previous, Utility.RandomInt(0, upper))
EndFunction

Int Function Opening() Global
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "randomPatronPoses", 1) == 0
        Return 3
    EndIf
    Return Draw(False, 0)
EndFunction

Int Function FollowUp(String service, Int previous) Global
    If JsonUtil.GetIntValue("/MMEAlerts/Settings", "randomPatronPoses", 1) == 0
        If previous == 2
            Return 3
        EndIf
        Return 2
    EndIf
    Return Draw(service == "sex", previous)
EndFunction

String Function Clip(Int pose) Global
    If pose == 1
        Return "AintICute"
    ElseIf pose == 2
        Return "AintIHot"
    ElseIf pose == 3
        Return "HandsBehindPose"
    ElseIf pose == 4
        Return "HelloMaster"
    ElseIf pose == 5
        Return "LikeMyBody"
    ElseIf pose == 6
        Return "Spankme1"
    ElseIf pose == 7
        Return "Crawling"
    ElseIf pose == 8
        Return "CrawlShowPuss"
    ElseIf pose == 9
        Return "KneelButtUp"
    ElseIf pose == 10
        Return "KneelButtUp2"
    ElseIf pose == 11
        Return "LayShowPussy"
    ElseIf pose == 12
        Return "LyingBackLegsSpread"
    ElseIf pose == 13
        Return "ShowYourButt"
    ElseIf pose == 14
        Return "Spankme7"
    EndIf
    Return ""
EndFunction

String Function InstalledEvent(Int pose) Global
    String name = Clip(pose)
    If name != "" && MiscUtil.FileExists("Data/meshes/actors/character/behaviors/FNIS_CP_Elsie_Behavior.hkx") && MiscUtil.FileExists("Data/meshes/actors/character/animations/CP_Elsie/" + name + ".hkx")
        Return "ELV" + name
    EndIf
    Return ""
EndFunction

Bool Function Backward(Int pose) Global
    Return pose == 6 || (pose >= 8 && pose <= 10) || pose == 13 || pose == 14
EndFunction

Float Function Heading(Float current, Float offset, Bool reverse) Global
    Float yaw = current + offset
    If reverse
        yaw += 180.0
    EndIf
    If yaw >= 360.0
        yaw -= 360.0
    ElseIf yaw < 0.0
        yaw += 360.0
    EndIf
    Return yaw
EndFunction

; Measure from the customer each time so two backward poses never add up.
Float Function Face(Actor maid, Actor customer, Int pose = 0) Global
    Float original = maid.GetAngleZ()
    Float yaw = Heading(original, maid.GetHeadingAngle(customer), Backward(pose))
    maid.SetAngle(maid.GetAngleX(), maid.GetAngleY(), yaw)
    Return original
EndFunction

Function Restore(Actor maid, Float original) Global
    If maid && original >= 0.0 && maid.Is3DLoaded() && !maid.IsDead() && !maid.IsInCombat()
        maid.SetAngle(maid.GetAngleX(), maid.GetAngleY(), original)
    EndIf
EndFunction
