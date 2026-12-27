Scriptname SKI_WidgetBase extends SKI_QuestBase Hidden
; Compile-only subset of the installed SkyUI interface. Never ship this file.
String Property WidgetName Auto
String Property WidgetRoot Auto
Bool Property Ready Auto
Event OnWidgetReset()
EndEvent
String Function GetWidgetSource()
EndFunction
String Function GetWidgetType()
EndFunction
