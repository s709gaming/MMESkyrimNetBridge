Scriptname SexLabFramework extends Quest

SexLabThread Function StartSceneEx(Actor[] akPositions, String[] asScenes, Actor akSubmissive = None, String asContext = "", ObjectReference akCenter = None, Int aiFurniture = 1, String asHook = "")
EndFunction

SexLabThread Function StartSceneExA(Actor[] akPositions, String[] asScenes, Actor[] akSubmissives, String asContext = "", ObjectReference akCenter = None, Int aiFurniture = 1, String asHook = "")
EndFunction

SexLabThread Function GetThread(Int aiThreadID)
EndFunction

sslThreadModel Function NewThread(Float TimeOut = 5.0)
    Return None
EndFunction

SexLabThread Function StartScene(Actor[] people, String tags, Actor sub = None, ObjectReference center = None, Int furniture = 1, String hookName = "")
    Return None
EndFunction
