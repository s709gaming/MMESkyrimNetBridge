Scriptname MMETrapEscape Hidden

; Copy the player's settings once. Leave TNTR's own quests and widgets alone.
; Slots 0..3 are buttons, 4 is the tap count, 5 is the time in ms.
; A sequence of direction indexes follows for the directional challenge.
Int[] Function Plan() Global
    Int[] empty
    If !Game.IsPluginInstalled("TNTR.esp")
        Return empty
    EndIf
    TNTRMCM menu = Game.GetFormFromFile(0xDFC, "TNTR.esp") as TNTRMCM
    If !menu
        Return empty
    EndIf
    Int[] keys = new Int[54]
    Bool pad = Game.UsingGamepad()
    If menu.TrapTypeint == 0
        TNTRControllerScript settings = Game.GetFormFromFile(0x86A, "TNTR.esp") as TNTRControllerScript
        If !settings
            Return empty
        EndIf
        keys[0] = Input.GetMappedKey("Forward")
        If pad
            keys[0] = 266
        EndIf
        keys[4] = settings.StrafeDifficulty * 10
        keys[5] = settings.StruggleDuration * 1000
        If keys[0] < 1 || keys[0] >= 282 || keys[4] < 1 || keys[5] < 1
            Return empty
        EndIf
        String button = menu.QTECustomKeyToString(keys[0])
        If pad
            button = "D-pad Up "
        ElseIf button == "! " || button == ""
            button = MMELocalization.Text("Forward") + " "
        EndIf
        Debug.Notification(button + "x " + keys[4])
        Return keys
    EndIf
    If menu.TrapTypeint != 1
        Return empty
    EndIf
    keys[0] = menu.QTECustomKeyUp
    keys[1] = menu.QTECustomKeyDown
    keys[2] = menu.QTECustomKeyLeft
    keys[3] = menu.QTECustomKeyRight
    String[] labels = new String[4]
    Int i = 0
    While i < 4
        If pad
            keys[i] = 266 + i
        EndIf
        If keys[i] < 1 || keys[i] >= 282 || keys.Find(keys[i]) != i
            Return empty
        EndIf
        If !pad
            labels[i] = menu.QTECustomKeyToString(keys[i])
            If labels[i] == "! " || labels[i] == ""
                If i == 0
                    labels[i] = "Up "
                ElseIf i == 1
                    labels[i] = "Down "
                ElseIf i == 2
                    labels[i] = "Left "
                Else
                    labels[i] = "Right "
                EndIf
            EndIf
        EndIf
        i += 1
    EndWhile
    If pad
        labels[0] = "Y"
        labels[1] = "A"
        labels[2] = "X"
        labels[3] = "B"
    EndIf
    keys[4] = (menu.QTEDifficulty * Utility.RandomFloat(1.0, 1.2) + 0.5) as Int
    keys[5] = (menu.QTELimitTime * 1000.0) as Int
    If keys[4] < 1 || keys[4] > 48 || keys[5] < 1
        Return empty
    EndIf
    String hint = ""
    i = 0
    While i < keys[4]
        Int direction = Utility.RandomInt(0, 3)
        keys[6 + i] = direction
        hint += labels[direction]
        i += 1
    EndWhile
    Debug.Notification(hint)
    Return keys
EndFunction
