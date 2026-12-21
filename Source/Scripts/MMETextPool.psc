Scriptname MMETextPool Hidden

; Read the new JSON list first. Use the older list only if the new one is missing. An
; empty or broken list still counts as present.
Bool Function IsBlank(String value) Global
    Int index = 0
    While index < StringUtil.GetLength(value)
        If StringUtil.AsOrd(StringUtil.Substring(value, index, 1)) > 32
            Return False
        EndIf
        index += 1
    EndWhile
    Return True
EndFunction

Function ReportFailure(String fileName, String pool, Actor subject, String reason) Global
    String reportKey = "MMEExtensions.TextPool.Alarm." + fileName + "." + pool + "." + reason
    Float now = Utility.GetCurrentRealTime()
    Float last = StorageUtil.GetFloatValue(None, reportKey, -100.0)
    If now < last || now - last >= 60.0
        StorageUtil.SetFloatValue(None, reportKey, now)
        MMELog.Alarm("[MME Text Pool] operation=read | file=" + fileName + " | pool=" + pool + " | actor=" + subject + " | " + reason)
    EndIf
EndFunction

String Function Entry(String fileName, String pool, Int index, Bool ordinary) Global
    If ordinary
        String itemPath = "." + pool + "[" + index + "]"
        If JsonUtil.IsPathString(fileName, itemPath)
            Return JsonUtil.GetPathStringValue(fileName, itemPath, "")
        EndIf
        Return ""
    EndIf
    Return JsonUtil.StringListGet(fileName, pool, index)
EndFunction

Bool Function HasCanonicalMember(String fileName, String pool) Global
    String[] members = JsonUtil.PathMembers(fileName, ".")
    If members.Length == 0
        Return False
    EndIf
    Return members.Find(pool) >= 0
EndFunction

String Function Pick(String fileName, String pool, String fallbackText, Actor subject, String sourceLabel) Global
    String[] personal = MMENarrationOverrides.PersonalPool(fileName, pool, subject)
    If personal.Length > 0
        Return personal[Utility.RandomInt(0, personal.Length - 1)]
    EndIf
    String reason = ""
    String poolPath = "." + pool
    Bool ordinary = False
    String sourceKind = "unresolved"
    Int count = 0
    If !JsonUtil.JsonExists(fileName)
        reason = "JSON file missing"
    ElseIf !JsonUtil.IsGood(fileName)
        reason = "JSON parse failure: " + JsonUtil.GetErrors(fileName)
    ElseIf !JsonUtil.IsPathObject(fileName, ".")
        reason = "JSON root is not an object"
    ElseIf HasCanonicalMember(fileName, pool)
        ordinary = True
        sourceKind = "ordinary"
        If !JsonUtil.IsPathArray(fileName, poolPath)
            reason = "canonical member is not an array"
        Else
            count = JsonUtil.PathCount(fileName, poolPath)
        EndIf
    ElseIf JsonUtil.IsPathObject(fileName, ".stringList")
        sourceKind = "legacy"
        count = JsonUtil.StringListCount(fileName, pool)
    Else
        reason = "canonical pool absent and no valid legacy stringList section"
    EndIf
    Int validCount = 0
    Bool diagnostic = MMELog.IsDiagnosticEnabled()
    Int selected = -1
    String result = fallbackText
    If reason == "" && count > 0
        ; Read each entry once. Blanks do not get a chance in the draw.
        String[] valid = Utility.CreateStringArray(count)
        Int[] positions
        If diagnostic
            positions = Utility.CreateIntArray(count)
        EndIf
        Int index = 0
        While index < count
            String candidate = Entry(fileName, pool, index, ordinary)
            If !IsBlank(candidate)
                valid[validCount] = candidate
                If diagnostic
                    positions[validCount] = index
                EndIf
                validCount += 1
            EndIf
            index += 1
        EndWhile
        If validCount > 0
            Int rank = Utility.RandomInt(0, validCount - 1)
            If diagnostic
                selected = positions[rank]
            EndIf
            result = valid[rank]
        Else
            reason = "pool missing, empty, or without nonblank string entries"
        EndIf
    ElseIf reason == ""
        reason = "pool missing, empty, or without nonblank string entries"
    EndIf
    If reason != ""
        ReportFailure(fileName, pool, subject, reason)
    ElseIf validCount != count
        ReportFailure(fileName, pool, subject, "invalid entries skipped")
    EndIf
    If diagnostic
        MMELog.MasterDiagnostic("[MME Text Pool] source=" + sourceLabel + " | file=" + fileName + " | pool=" + pool + " | format=" + sourceKind + " | count=" + count + " | valid=" + validCount + " | index=" + selected + " | actor=" + subject + " | fallback reason=" + reason)
    EndIf
    Return result
EndFunction
