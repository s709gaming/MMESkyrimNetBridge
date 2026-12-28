Scriptname MMENativeTests Hidden

; Return total, failures and a bit for each failed binding. Never change the save.
Int[] Function Run(Int runId) Global
    Int[] checks = new Int[3]
    If runId <= 0 || !MMEDevQuickStart.Enabled()
        Return checks
    EndIf
    Int[] reply = MMEExtensionsNative.RunNativeRegression(runId)
    If !reply || reply.Length != 4 || reply[0] != 1 || reply[1] != runId || reply[2] != 24 || reply[3] < 0 || reply[3] > reply[2]
        Return checks
    EndIf
    checks[0] = reply[2]
    checks[1] = reply[3]

    ; Pass local arrays through the installed DLL. Health and combat only change the first flag.
    Actor[] room = new Actor[2]
    room[1] = Game.GetPlayer()
    Form[] trained = new Form[2]
    Int[] absent = MMEExtensionsNative.MilkMagicRoom(room, trained, 0.5)
    Check(checks, 1, absent && absent.Length == 1 && absent[0] == 1)
    trained[1] = room[1]
    Int[] match = MMEExtensionsNative.MilkMagicRoom(room, trained, 0.5)
    Check(checks, 2, match && match.Length == 2 && match[1] == 1 && (match[0] == 0 || match[0] == 1))
    Check(checks, 4, MMEExtensionsNative.SameToolValue("1", "1.0") && !MMEExtensionsNative.SameToolValue("bad", "0"))
    Check(checks, 8, MMEExtensionsNative.MilkBarRevision() > 0)
    Int[] sounds = MMEExtensionsNative.GetMovementSoundIDsForPace(-1)
    Check(checks, 16, sounds && sounds.Length == 1 && sounds[0] == 0)
    Return checks
EndFunction

Function Check(Int[] checks, Int flag, Bool passed) Global
    checks[0] = checks[0] + 1
    If !passed
        checks[1] = checks[1] + 1
        checks[2] = checks[2] + flag
    EndIf
EndFunction
