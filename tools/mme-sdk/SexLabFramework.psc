Scriptname SexLabFramework extends Quest

; Compile-time shim only. The installed SexLab framework provides the runtime API.
sslAnimationSlots Property AnimSlots Auto
Bool Property Enabled Auto

sslThreadModel Function NewThread(Float timeout = 30.0)
    Return None
EndFunction

sslThreadController Function GetController(Int threadID)
    Return None
EndFunction

sslThreadController Function GetActorController(Actor actorRef)
    Return None
EndFunction

Int Function StartSex(Actor[] positions, sslBaseAnimation[] animations, Actor victim = None, ObjectReference centerOn = None, Bool allowBed = True, String hook = "")
    Return -1
EndFunction

Bool Function IsStrippable(Form ItemRef)
    Return True
EndFunction

Bool Function IsActorActive(Actor ActorRef)
    Return False
EndFunction

Bool Function IsValidActor(Actor ActorRef)
    Return False
EndFunction

sslBaseVoice Function PickVoice(Actor ActorRef)
    Return None
EndFunction

Actor[] Function SortActors(Actor[] positions, Bool femaleFirst = True)
    Return positions
EndFunction
sslBaseAnimation[] Function PickAnimationsByActors(Actor[] positions, Int limit = 64, Bool aggressive = False)
    Return None
EndFunction
