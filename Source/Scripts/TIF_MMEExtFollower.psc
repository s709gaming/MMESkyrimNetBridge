Scriptname TIF_MMEExtFollower extends TopicInfo Hidden

Function Fragment_Invite(ObjectReference speaker)
    (GetOwningQuest() as MMEActorManager).Choose(speaker as Actor, False, Utility.GetCurrentRealTime())
EndFunction

Function Fragment_Dismiss(ObjectReference speaker)
    (GetOwningQuest() as MMEActorManager).Choose(speaker as Actor, True, Utility.GetCurrentRealTime())
EndFunction
