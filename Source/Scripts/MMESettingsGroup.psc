Scriptname MMESettingsGroup Hidden

; Snapshots belong to this save. Restoring file preferences can affect other saves.
; Save values only. No timer, automatic export or file path supplied by the caller.
String Function Preset(String name) Global
    If name == "quiet"
        Return "original.MilkMsgs=Off,original.MilkCntMsgs=Off,original.MilkEMsgs=Off,original.MilkStory=Off,original.Comments=0,general.enableReactionSounds=Off"
    ElseIf name == "gentle"
        Return "original.PainKills=Off,original.MilkingDrainsSP=Off,original.MilkingDrainsMP=Off,original.MilkingReq40PctMilk=Off"
    ElseIf name == "standard"
        Return "general.Production=100,general.Speed=10,general.Duration=5,general.Prices=1"
    EndIf
    Return ""
EndFunction

String Function Add(String items, String entry) Global
    If items == ""
        Return entry
    EndIf
    Return items + "," + entry
EndFunction

String Function PageKeys(String section) Global
    If section == "quick"
        Return MMEMCMSettings.Keys()
    EndIf
    String rows = MMEMCMSettings.Request(section, "page", "-", "Tool")
    If rows == ""
        Return ""
    EndIf
    String[] entries = StringUtil.Split(rows, "|")
    Int i = 0
    String keys = ""
    While i < entries.Length
        String[] parts = StringUtil.Split(entries[i], "~")
        If parts.Length == 4 && parts[1] != "toggle"
            keys = Add(keys, section + "." + parts[0])
        EndIf
        i += 1
    EndWhile
    Return keys
EndFunction

; Check every key before the first write. A failed write leaves the prior values in undo.
String Function Run(String mode, String packed, Bool applyChange) Global
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    String slot = StringUtil.Substring(packed, 0, 1)
    String items = StringUtil.Substring(packed, 1)
    String root = "MME.Support.Settings."
    If mode == "restore"
        items = StorageUtil.GetStringValue(None, root + slot, "")
    ElseIf mode == "undo"
        items = StorageUtil.GetStringValue(None, root + "Undo", "")
    ElseIf mode == "preset"
        items = Preset(items)
    ElseIf mode == "defaults" || mode == "capture"
        If StringUtil.Find(items, ".") < 0
            items = PageKeys(items)
        EndIf
    ElseIf mode != "batch"
        Return "invalid"
    EndIf
    If items == ""
        Return "stage=blocked|reason=Empty snapshot or unknown page or preset"
    EndIf
    String[] entries = StringUtil.Split(items, ",")
    Int count = entries.Length
    If count < 1 || count > 96
        Return "stage=blocked|reason=Choose 1 to 96 keys"
    EndIf
    String[] keys = Utility.CreateStringArray(count)
    String[] old = Utility.CreateStringArray(count)
    String[] values = Utility.CreateStringArray(count)
    Int i = 0
    Int changed = 0
    String previous = ""
    String report = "|mode=" + mode + "|slot=" + slot
    Bool pageOnly = mode == "defaults" || mode == "capture"
    While i < count
        String[] pair = StringUtil.Split(entries[i], "=")
        If pair.Length < 1 || (pageOnly && entries[i] != pair[0]) || (!pageOnly && (pair.Length != 2 || entries[i] != pair[0] + "=" + pair[1])) || keys.Find(pair[0]) >= 0
            Return "stage=blocked|reason=Invalid or duplicate entry"
        EndIf
        String selectedKey = pair[0]
        String[] row = StringUtil.Split(MMEMCMSettings.Request(selectedKey, "describe", "", "Tool"), "|")
        If row.Length < 5
            Return "stage=blocked|reason=Setting unavailable|key=" + selectedKey
        EndIf
        keys[i] = selectedKey
        old[i] = row[1]
        values[i] = row[2]
        If !pageOnly
            values[i] = pair[1]
        ElseIf mode == "capture"
            values[i] = old[i]
        EndIf
        String choices = MMEMCMSettings.Request(selectedKey, "choices", "", "Tool")
        If !MMEExtensionsNative.ToolValueAllowed(old[i], choices) || !MMEExtensionsNative.ToolValueAllowed(values[i], choices)
            Return "stage=blocked|key=" + selectedKey + "|reason=Unavailable or outside limits. Inspect this setting first"
        EndIf
        If !MMEExtensionsNative.SameToolValue(old[i], values[i])
            If selectedKey == "original.Mastery" && !MMEOriginalControls.HasSlots(MMEState.Milk(), values[i] as Int)
                Return "stage=blocked|reason=This change could hide occupied slots"
            EndIf
            If count > 1 && (selectedKey == "original.BreastVolumeScale" || selectedKey == "original.BreastScaleLimit")
                Return "stage=blocked|reason=Change volume units or capacity limits separately|key=" + selectedKey
            EndIf
            changed += 1
        EndIf
        If mode == "capture" || !MMEExtensionsNative.SameToolValue(old[i], values[i])
            report += "|" + selectedKey + "=" + old[i] + " -> " + values[i]
        EndIf
        i += 1
    EndWhile
    report += "|count=" + count + "|changes=" + changed
    If !applyChange
        Return "stage=preview" + report
    EndIf
    If session != MMEExtensionsNative.GetMovementSlapSession()
        Return "stage=interrupted|reason=Game reloaded"
    EndIf
    If mode == "capture"
        String snapshot = ""
        i = 0
        While i < count
            snapshot = Add(snapshot, keys[i] + "=" + old[i])
            i += 1
        EndWhile
        StorageUtil.SetStringValue(None, root + slot, snapshot)
        Return "stage=saved|verified=" + (StorageUtil.GetStringValue(None, root + slot) == snapshot) + report
    EndIf
    If changed == 0
        Return "stage=unchanged|verified=True" + report
    EndIf
    Int written = 0
    i = 0
    While i < count
        If session != MMEExtensionsNative.GetMovementSlapSession()
            Return "stage=interrupted|reason=Game reloaded|written=" + written
        EndIf
        If !MMEExtensionsNative.SameToolValue(old[i], values[i])
            String now = MMEMCMSettings.Request(keys[i], "get", "", "Tool")
            If !MMEExtensionsNative.SameToolValue(old[i], now)
                Return "stage=interrupted|reason=Value changed. Inspect again|written=" + written + "|key=" + keys[i]
            EndIf
            ; Never include untouched settings in undo after an interrupted batch.
            previous = Add(previous, keys[i] + "=" + old[i])
            StorageUtil.SetStringValue(None, root + "Undo", previous)
            If StorageUtil.GetStringValue(None, root + "Undo") != previous
                Return "stage=partial|reason=Cannot store undo|written=" + written
            EndIf
            String result = MMEMCMSettings.Request(keys[i], "set", values[i], "Tool")
            now = MMEMCMSettings.Request(keys[i], "get", "", "Tool")
            If !MMEExtensionsNative.SameToolValue(result, values[i]) || !MMEExtensionsNative.SameToolValue(now, values[i])
                Return "stage=partial|verified=False|written=" + written + "|key=" + keys[i] + "|reason=" + result
            EndIf
            written += 1
        EndIf
        i += 1
    EndWhile
    Return "stage=checked|verified=True|written=" + written + report
EndFunction
