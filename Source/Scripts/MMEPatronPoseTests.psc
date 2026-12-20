Scriptname MMEPatronPoseTests Hidden

; Exercise every possible draw without moving actors or changing settings.
Function Run(Int[] checks) Global
    Int opening = 1
    While opening <= 6
        Int roll = 0
        Bool valid = MMEPatronPoses.Pick(False, 0, opening - 1) == opening
        While roll < 9
            If roll < 5
                Int regular = MMEPatronPoses.Pick(False, opening, roll)
                valid = valid && regular != opening && regular <= 6 && regular >= 1
            EndIf
            If opening != 6 || roll < 8
                Int special = MMEPatronPoses.Pick(True, opening, roll)
                valid = valid && special != opening && special >= 6 && special <= 14 && MMEPatronPoses.Clip(special) != ""
            EndIf
            roll += 1
        EndWhile
        MMEPatronServiceTests.Check(checks, valid, "pose choices for opening " + opening)
        opening += 1
    EndWhile
    MMEPatronServiceTests.Check(checks, MMEPatronPoses.Heading(350.0, 25.0, False) == 15.0 && MMEPatronPoses.Heading(5.0, -20.0, True) == 165.0, "patron facing")
EndFunction
