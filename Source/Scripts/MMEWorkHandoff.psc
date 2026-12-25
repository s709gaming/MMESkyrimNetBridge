Scriptname MMEWorkHandoff Hidden

; Only explicit Work Here can borrow an active follower. A teammate flag isn't ownership.
Bool Function Supported(String owner) Global
    Return owner == "sever" || owner == "nff"
EndFunction

; Preserve who was waiting, who joined just for work and who had a timed NFF wait.
; Bits 1/2 identify Sever/NFF, 4 was waiting, 8 temporary slot, 16 timed wait.
; Higher bits store the original NFF alias or one SeverActions recovery attempt.
Bool Function Matches(Int token, String owner) Global
    Return (owner == "sever" && Math.LogicalAnd(token, 3) == 1) || (owner == "nff" && Math.LogicalAnd(token, 3) == 2)
EndFunction

Bool Function Active(Actor who, Int token, String owner) Global
    If !token
        Return owner == "mme"
    EndIf
    Return Matches(token, owner) && who.GetAV("WaitingForPlayer") > 0
EndFunction

FollowerAliasScript Function NetherSlot(Actor who, Int token = 0) Global
    Quest followers = Game.GetFormFromFile(0x750BA, "Skyrim.esm") as Quest
    Int i = 2
    Int last = 11
    If token >= 32
        i = token / 32
        last = i
    EndIf
    While followers && i <= last
        ReferenceAlias member = followers.GetAlias(i) as ReferenceAlias
        If member && member.GetActorRef() == who
            Return member as FollowerAliasScript
        EndIf
        i += 1
    EndWhile
    Return None
EndFunction

; NFF reissues Wait when the cell unloads. Keep its catch-up guard but stop dismissal.
Bool Function Check(Actor who, Int token, String owner) Global
    If !Active(who, token, owner)
        Return False
    ElseIf owner != "nff"
        Return True
    EndIf
    FollowerAliasScript member = NetherSlot(who, token)
    If !member
        Return False
    ElseIf member.isWaiting
        If who.Is3DLoaded()
            ; A new order from NFF while present takes priority over work.
            Return False
        EndIf
        member.isWaiting = False
        MMELog.MasterDiagnostic("[MME Followers] work paused NFF wait timer on unload actor=" + who)
    EndIf
    Return True
EndFunction

Int Function Begin(Actor who, String owner, Bool temporary) Global
    Bool waiting = who.GetAV("WaitingForPlayer") > 0
    Int token = 0
    If owner == "sever" && Game.GetModByName("SeverActions.esp") != 255
        ; An automatic rest in a safe inn is still a follow order.
        waiting = waiting && !StorageUtil.GetIntValue(who, "SeverActions_InSafeInteriorSandbox", 0)
        If !MMEWorkSever.Hold(who, waiting)
            Return 0
        EndIf
        token = 1
    ElseIf owner == "nff" && Game.GetModByName("nwsFollowerFramework.esp") != 255
        FollowerAliasScript member = NetherSlot(who)
        If !member
            Return 0
        EndIf
        token = 2 + member.GetID() * 32
        ; NFF's ordinary Wait starts a dismissal timer. Freeze only a pre-existing timer.
        If member.isWaiting
            If waiting
                StorageUtil.SetFloatValue(who, "MMEExt.WorkWait", member.waitTime - Utility.GetCurrentGameTime())
                token += 16
            EndIf
            member.isWaiting = False
        EndIf
        If !waiting
            who.SetAV("WaitingForPlayer", 1)
        EndIf
    Else
        Return 0
    EndIf
    If waiting
        token += 4
    EndIf
    If temporary
        token += 8
    EndIf
    Return token
EndFunction

Function Finish(Actor who, Int token, Package localWork) Global
    If !token || !who || who.IsDeleted()
        Return
    EndIf
    ActorUtil.RemovePackageOverride(who, localWork)
    String owner = MMEFollowerCompatibility.Owner(who, MMEExtensionsNative.FollowerFacts(who, False))
    ; A dismissal, a new owner or a direct Follow command supersedes our saved order.
    If Active(who, token, owner)
        If owner == "sever"
            MMEWorkSever.ReturnFollower(who, Math.LogicalAnd(token, 4) != 0)
        ElseIf owner == "nff"
            FollowerAliasScript member = NetherSlot(who, token)
            If member && !member.isWaiting
                If Math.LogicalAnd(token, 16)
                    member.waitTime = Utility.GetCurrentGameTime() + StorageUtil.GetFloatValue(who, "MMEExt.WorkWait")
                    member.isWaiting = True
                    member.RegisterForUpdateGameTime(1.0)
                ElseIf !Math.LogicalAnd(token, 4)
                    who.SetAV("WaitingForPlayer", 0)
                EndIf
            EndIf
        EndIf
    EndIf
    If Math.LogicalAnd(token, 16)
        StorageUtil.UnsetFloatValue(who, "MMEExt.WorkWait")
    EndIf
EndFunction
