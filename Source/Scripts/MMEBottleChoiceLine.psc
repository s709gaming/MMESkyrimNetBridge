Scriptname MMEBottleChoiceLine extends TopicInfo Hidden

Int Property Decision Auto

Function Fragment_0(ObjectReference akSpeakerRef)
    MMEPatronEncounterPlayerAlias host = GetOwningQuest().GetAlias(0) as MMEPatronEncounterPlayerAlias
    If host
        host.BottleChoice(akSpeakerRef as Actor, Decision)
    EndIf
EndFunction
