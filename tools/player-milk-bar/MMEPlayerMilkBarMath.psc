Scriptname MMEPlayerMilkBarMath Hidden
Float Function Percent(Float amount, Float maximum) Global
    If amount < 0.0 || maximum <= 0.0
        Return -1.0
    EndIf
    Return amount * 100.0 / maximum
EndFunction

Bool Function Changed(Bool shown, Float amount, Float maximum, Float previous, Float capacity) Global
    Return !shown || amount != previous || maximum != capacity
EndFunction
