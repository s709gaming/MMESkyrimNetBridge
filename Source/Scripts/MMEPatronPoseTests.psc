Scriptname MMEPatronPoseTests Hidden

; Exercise every possible draw without moving actors or changing settings.
Function Run(Int[] checks) Global
    Int opening = 1
    While opening <= 5
        Int roll = 0
        Bool valid = MMEPatronPoses.Pick(False, 0, opening - 1) == opening
        valid = valid && !MMEPatronPoses.Backward(opening)
        While roll < 9
            If roll < 4
                Int regular = MMEPatronPoses.Pick(False, opening, roll)
                valid = valid && regular != opening && regular <= 5 && regular >= 1
            EndIf
            Int special = MMEPatronPoses.Pick(True, opening, roll)
            valid = valid && special == 6 + roll && MMEPatronPoses.Clip(special) != ""
            roll += 1
        EndWhile
        MMEPatronServiceTests.Check(checks, valid, "pose choices for opening " + opening)
        opening += 1
    EndWhile
    MMEPatronServiceTests.Check(checks, MMEPatronPoses.Clip(6) == "Spankme1" && MMEPatronPoses.Backward(6), "Spankme1 is a special follow-up only")
    MMEPatronServiceTests.Check(checks, MMEPatronPoses.Heading(350.0, 25.0, False) == 15.0 && MMEPatronPoses.Heading(5.0, -20.0, True) == 165.0, "patron facing")
EndFunction
