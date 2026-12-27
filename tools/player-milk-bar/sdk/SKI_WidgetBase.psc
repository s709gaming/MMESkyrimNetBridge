Scriptname SKI_WidgetBase extends SKI_QuestBase Hidden
; Compile-only subset of the installed SkyUI interface. Never ship this file.
String Property WidgetName Auto
Bool Property RequireExtend Auto
; SkyUI computes these properties. Auto would compile direct reads of missing fields.
String Property WidgetRoot
    String Function Get()
    EndFunction
EndProperty
Bool Property Ready
    Bool Function Get()
    EndFunction
EndProperty
Event OnWidgetReset()
EndEvent
String Function GetWidgetSource()
EndFunction
String Function GetWidgetType()
EndFunction
