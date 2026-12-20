Scriptname SexlabRegistry Hidden

Int Function GetSex(Actor akActor, Bool abIgnoreOverwrite) Global Native
Bool Function ValidateScene(String asSceneID, Actor[] akPositions, String asTags, Actor akSubmissive) Global Native
Bool Function SceneExists(String asID) Global Native
String[] Function LookupScenes(Actor[] akPositions, String asTags, Actor akSubmissive, Int aiFurniturePreference, ObjectReference akCenter) Global Native
String[] Function ValidateScenes(String[] asSceneIDs, Actor[] akPositions, String asTags, Actor akSubmissive) Global Native
