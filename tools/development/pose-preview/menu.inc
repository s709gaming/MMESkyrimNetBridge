String Property PreviewOwner = "" Auto Hidden
Bool Property PreviewStop Auto Hidden
Bool Property PreviewFirstPerson Auto Hidden
Bool previewQueued

Function DrawPosePreview()
    String label = "START"
    Int flags = OPTION_FLAG_NONE
    If PreviewOwner != ""
        label = "STOP"
    ElseIf !MMEPosePreview.Available()
        label = "Unavailable"
        flags = OPTION_FLAG_DISABLED
    EndIf
    AddTextOptionST("TestElsiePoses", "Test Pose Animations", label, flags)
EndFunction

State TestElsiePoses
    Event OnHighlightST()
        If !MMEPosePreview.Available()
            SetInfoText("Elsie animations not installed. Enable the poses and generate behaviors.")
        Else
            SetInfoText("Close the menu to preview each pose for 10 seconds. Move or return here to stop.")
        EndIf
    EndEvent
    Event OnSelectST()
        If PreviewOwner == ""
            PreviewOwner = "PosePreview." + Utility.RandomInt(1, 2000000000)
            previewQueued = True
            PreviewStop = False
            SetTextOptionValueST("STOP")
        ElseIf previewQueued
            ClearPosePreview()
            SetTextOptionValueST("START")
        Else
            PreviewStop = True
            SetTextOptionValueST("Stopping")
        EndIf
    EndEvent
EndState

; Let SkyUI finish closing before the first pose. No timer runs while idle.
Event OnPosePreview(String eventName, String owner, Float value, Form sender)
    If sender != Self || owner != PreviewOwner || !previewQueued
        Return
    EndIf
    previewQueued = False
    UnregisterForModEvent("MME_TestElsiePoses")
    Utility.Wait(0.35)
    If owner == PreviewOwner
        RegisterForControl("Forward")
        RegisterForControl("Back")
        RegisterForControl("Strafe Left")
        RegisterForControl("Strafe Right")
        MMEPosePreview.Play(Self, owner)
    EndIf
EndEvent

; Some poses hold the player in place even when a movement key is pressed.
Event OnControlDown(String control)
    If PreviewOwner != "" && !Utility.IsInMenuMode()
        PreviewStop = True
    EndIf
EndEvent

Function ClearPosePreview()
    MMEPosePreview.PreviewCamera(False)
    If PreviewOwner == ""
        Return
    EndIf
    UnregisterForControl("Forward")
    UnregisterForControl("Back")
    UnregisterForControl("Strafe Left")
    UnregisterForControl("Strafe Right")
    Actor player = Game.GetPlayer()
    String owner = PreviewOwner
    PreviewStop = True
    previewQueued = False
    UnregisterForModEvent("MME_TestElsiePoses")
    If MMEAnimationSafety.Owns(player, owner)
        MMEReactionAnimation.Reset(player, owner, "Pose preview", False)
    EndIf
    If PreviewFirstPerson && MMEAnimationSafety.GetOwner(player) == "" && MMEAnimationSafety.ExternalResetBlockReason(player, MMEState.Milk()) == ""
        Game.ForceFirstPerson()
    EndIf
    PreviewFirstPerson = False
    PreviewOwner = ""
EndFunction
