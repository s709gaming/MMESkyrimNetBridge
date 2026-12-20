Scriptname MMEPosePreview Hidden
{Preview Elsie's solo poses on the player. Only the temporary test mod uses this script.}

String Function Folder() Global
    Return "Data/meshes/actors/character/animations/CP_Elsie/"
EndFunction

Bool Function Available() Global
    Return MiscUtil.FileExists("Data/meshes/actors/character/behaviors/FNIS_CP_Elsie_Behavior.hkx") && MiscUtil.FileExists(Folder() + "FNIS_CP_Elsie_List.txt")
EndFunction

; The redressing clips play once. Only the following poses loop.
String[] Function Poses() Global
    String[] names = new String[19]
    names[0] = "ELVAintICute"
    names[1] = "ELVAintIHot"
    names[2] = "ELVCrawling"
    names[3] = "ELVCrawlShowPuss"
    names[4] = "ELVHandsBehindPose"
    names[5] = "ELVHelloMaster"
    names[6] = "ELVHornyA"
    names[7] = "ELVHornyB"
    names[8] = "ELVHornyC"
    names[9] = "ELVHornyD"
    names[10] = "ELVHornyE"
    names[11] = "ELVKneelButtUp"
    names[12] = "ELVKneelButtUp2"
    names[13] = "ELVLayShowPussy"
    names[14] = "ELVLikeMyBody"
    names[15] = "ELVLyingBackLegsSpread"
    names[16] = "ELVShowYourButt"
    names[17] = "ELVSpankme1"
    names[18] = "ELVSpankme7"
    Return names
EndFunction

String Function Clip(String pose) Global
    ; Only the five Horny clips keep ELV in the filename.
    If StringUtil.Find(pose, "ELVHorny") == 0
        Return Folder() + pose + ".hkx"
    EndIf
    Return Folder() + StringUtil.Substring(pose, 3) + ".hkx"
EndFunction

; Keep the camera free. Stop if the player moves away or another scene starts.
String Function Hold(MMEAlertsMCM menu, Actor player, MilkQUEST milk, String owner, Float started) Global
    Float deadline = started + 10.0
    While !menu.PreviewStop && menu.PreviewOwner == owner
        If !MMEAnimationSafety.Owns(player, owner)
            Return "another animation started"
        EndIf
        If MMEExtensionsNative.IsPlayerMovingOnFoot()
            Return "player moved"
        EndIf
        If player.IsInCombat() || player.IsDead()
            Return "player busy"
        EndIf
        Float tick = 0.8
        Bool finishing = deadline - Utility.GetCurrentRealTime() <= 1.0
        If finishing
            ; Leave room for the scene checks inside each ten-second hold.
            String blocked = MMEAnimationSafety.GetResetBlockReason(player, milk, owner)
            If blocked != ""
                Return blocked
            EndIf
            tick = deadline - Utility.GetCurrentRealTime()
            If tick < 0.03
                Return ""
            EndIf
        EndIf
        Float before = Utility.GetCurrentRealTime()
        Utility.Wait(tick)
        Float extra = Utility.GetCurrentRealTime() - before - tick
        If extra > 0.5
            ; Time spent in a menu should not skip the next pose.
            deadline += extra
        ElseIf finishing
            Return ""
        EndIf
    EndWhile
    Return ""
EndFunction

; The idle camera hides the pose names after two minutes. Keep the old delay
; in memory across save loads. Never write it to a file.
Function PreviewCamera(Bool starting) Global
    String ini = "fAutoVanityModeDelay:Camera"
    String temp = "/MMEAlerts/TemporaryPosePreview"
    Float delay = Utility.GetINIFloat(ini)
    If starting
        If delay > 0.0 && delay < 300.0
            JsonUtil.SetFloatValue(temp, "delay", delay)
            Utility.SetINIFloat(ini, 300.0)
        EndIf
    Else
        Float previous = JsonUtil.GetFloatValue(temp, "delay", 0.0)
        If previous > 0.0
            If delay == 300.0
                Utility.SetINIFloat(ini, previous)
            EndIf
            JsonUtil.UnsetFloatValue(temp, "delay")
        EndIf
    EndIf
EndFunction

Function Play(MMEAlertsMCM menu, String owner) Global
    Actor player = Game.GetPlayer()
    MilkQUEST milk = MMEState.Milk()
    String[] names = Poses()
    String reason = MMEAnimationSafety.GetStartBlockReason(player, milk)
    If !Available()
        reason = "Elsie animations not installed"
    ElseIf reason == ""
        If !MMEAnimationSafety.TryAcquire(player, owner)
            reason = "another animation started"
        Else
            PreviewCamera(True)
            menu.PreviewFirstPerson = Game.GetCameraState() == 0
            If menu.PreviewFirstPerson
                Game.ForceThirdPerson()
                Utility.Wait(0.4)
            EndIf
        EndIf
    EndIf

    Int i = 0
    Int skipped = 0
    While i < names.Length && reason == "" && !menu.PreviewStop && menu.PreviewOwner == owner
        String pose = names[i]
        If !MiscUtil.FileExists(Clip(pose))
            If skipped == 0
                MMELog.Alarm("[MME Pose] player preview missing clip: " + pose)
            EndIf
            skipped += 1
            Debug.Notification("Missing pose: " + pose)
        ElseIf !MMEAnimationSafety.Owns(player, owner)
            reason = "another animation started"
        Else
            Float start = Utility.GetCurrentRealTime()
            Debug.SendAnimationEvent(player, pose)
            Debug.Notification("Pose " + (i + 1) + "/" + names.Length + " - " + pose)
            MMELog.MasterDiagnostic("[MME Pose] start " + pose + " at=" + start)
            reason = Hold(menu, player, milk, owner, start)
        EndIf
        i += 1
    EndWhile
    If menu.PreviewOwner != owner
        Return
    EndIf
    If menu.PreviewStop
        reason = "stopped"
    EndIf
    menu.ClearPosePreview()
    If reason != ""
        Debug.Notification("Pose preview: " + reason)
    ElseIf skipped > 0
        Debug.Notification("Pose preview finished. Missing poses: " + skipped)
    Else
        Debug.Notification("Pose preview finished.")
    EndIf
    MMELog.MasterDiagnostic("[MME Pose] done | skipped=" + skipped + " reason=" + reason)
EndFunction
