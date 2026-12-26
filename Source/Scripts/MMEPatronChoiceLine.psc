Scriptname MMEPatronChoiceLine extends TopicInfo Hidden

Int Property Decision Auto ; 0 asks, 1 accepts, 2 declines

Function Fragment_0(ObjectReference akSpeakerRef)
    MMEPatronEncounterController controller = GetOwningQuest() as MMEPatronEncounterController
    If controller != None
        controller.PlayerChoice(akSpeakerRef as Actor, Decision)
    EndIf
EndFunction
