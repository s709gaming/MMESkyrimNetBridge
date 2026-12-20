Scriptname TIF_MMEExtFollower extends TopicInfo Hidden

Function Fragment_Invite(ObjectReference speaker)
    (GetOwningQuest() as MMEActorManager).Choose(speaker as Actor, False, Utility.GetCurrentRealTime())
EndFunction

; Open after the spoken reply so the inventory doesn't interrupt it.
Function Fragment_Trade(ObjectReference speaker)
    (GetOwningQuest() as MMEActorManager).Trade(speaker as Actor, Utility.GetCurrentRealTime())
EndFunction

Function Fragment_Dismiss(ObjectReference speaker)
    (GetOwningQuest() as MMEActorManager).Choose(speaker as Actor, True, Utility.GetCurrentRealTime())
EndFunction

Function Fragment_Wait(ObjectReference speaker)
    Float clicked = Utility.GetCurrentRealTime()
    MMEActorManager manager = GetOwningQuest() as MMEActorManager
    manager.ChangeOrder(speaker as Actor, True, manager.Revision, clicked)
EndFunction

Function Fragment_Resume(ObjectReference speaker)
    Float clicked = Utility.GetCurrentRealTime()
    MMEActorManager manager = GetOwningQuest() as MMEActorManager
    manager.ChangeOrder(speaker as Actor, False, manager.Revision, clicked)
EndFunction

Function Fragment_Work(ObjectReference speaker)
    Float clicked = Utility.GetCurrentRealTime()
    MMEActorManager manager = GetOwningQuest() as MMEActorManager
    manager.Assign(speaker as Actor, True, True, manager.Revision, clicked)
EndFunction

Function Fragment_Rest(ObjectReference speaker)
    Fragment_Wait(speaker)
EndFunction
